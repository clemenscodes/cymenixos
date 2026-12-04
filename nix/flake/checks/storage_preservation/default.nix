{
  closureInfo,
  core,
  coreutils,
  dosfstools,
  e2fsprogs,
  gnugrep,
  lib,
  machine_run,
  mtools,
  nix,
  platform,
  util-linux,
  writeShellApplication,
}:
let
  inherit (core) process;
  inherit (machine_run) report_program rest_invocation;
  target_serial = "cymenixos-target";
  target_disk = "/dev/disk/by-id/virtio-${target_serial}";
  system_identifier = "5b6a4f8e-2d1c-4e3b-9a7f-1c2d3e4f5a6b";
  foreign_identifier = "7c8d9e0f-1a2b-4c3d-8e4f-5a6b7c8d9e0f";
  system_type = "C12A7328-F81F-11D2-BA4B-00A0C93EC93B";
  data_type = "EBD0A0A2-B9E5-4433-87C0-68B6B72699C7";
  target_system = {
    users.adapter = "account_database";
    hardware = {
      disks.target.serial = target_serial;
      firmware.platform.adapter = "uefi";
      processor.adapter = "amd";
    };
    startup.bootloader = {
      adapter = "grub_efi";
      menu.timeout = 0;
    };
    storage = {
      adapter = "linux";
      root = {
        pool = "system";
        partition = "root";
      };
      pools.system = {
        adapter = "gpt";
        disks = [ "target" ];
        firmware.adapter = "uefi";
        partitions = {
          shared = {
            position = 1;
            preservation = {
              identifier = system_identifier;
              kind = "efi_system";
            };
          };
          windows = {
            position = 2;
            preservation.identifier = foreign_identifier;
          };
          root = {
            position = 3;
            filesystem.adapter = "ext4";
          };
        };
      };
      disks.adapter = "device";
    };
  };
  target_flavor = lib.recursiveUpdate machine_run.console_flavor {
    base.userland.adapter = "busybox";
  };
  target = platform.machine {
    system = target_system;
    flavors = {
      default_flavor = "console";
      console = target_flavor;
    };
  };
  cymenixos = "${platform.transition_program}/bin/cymenixos";
  closure = closureInfo { rootPaths = [ target.generation ]; };
  preservation_probe = writeShellApplication {
    name = "preservation-probe";
    runtimeInputs = [
      coreutils
      dosfstools
      e2fsprogs
      gnugrep
      mtools
      nix
      util-linux
    ];
    text = ''
      report() {
        ${report_program} "probe: $1"
      }
      error_report() {
        ${report_program} "error: probe: $1"
        exit 1
      }
      export MTOOLS_SKIP_CHECK=1
      report "installer ready"
      if [ -b ${target_disk}-part3 ]; then
        exit 0
      fi
      sfdisk --quiet ${target_disk} <<'TABLE'
      label: gpt
      start=2048, size=204800, type=${system_type}, uuid=${system_identifier}, name=EFI
      size=409600, type=${data_type}, uuid=${foreign_identifier}, name=Windows
      TABLE
      install --directory --mode=0700 /run/foreign/windows /run/foreign/system
      echo "windows" > /run/foreign/windows/marker
      echo "boot manager" > /run/foreign/system/marker
      mke2fs -q -t ext4 -d /run/foreign/windows ${target_disk}-part2
      if ! format_text=$(mkfs.vfat -F 32 ${target_disk}-part1 2>&1); then
        error_report "mkfs.vfat: $format_text"
      fi
      mmd -i ${target_disk}-part1 ::/EFI ::/EFI/Microsoft
      mcopy -i ${target_disk}-part1 /run/foreign/system/marker ::/EFI/Microsoft/marker
      report "foreign system written"
      ${cymenixos} install ${target.generation} --closure ${closure}
      for number in 1 2; do
        identifier=$(sfdisk --part-uuid ${target_disk} "$number")
        identifier_text="''${identifier,,}"
        case "$number" in
        1)
          expected_identifier=${system_identifier}
          ;;
        2)
          expected_identifier=${foreign_identifier}
          ;;
        esac
        if [ "$identifier_text" != "$expected_identifier" ]; then
          error_report "partition $number has $identifier_text"
        fi
      done
      windows_text=$(debugfs -R "cat /marker" ${target_disk}-part2 2>&1 | tail --lines 1)
      if [ "$windows_text" != windows ]; then
        error_report "foreign data $windows_text"
      fi
      system_text=$(mtype -i ${target_disk}-part1 ::/EFI/Microsoft/marker)
      if [ "$system_text" != "boot manager" ]; then
        error_report "foreign boot manager $system_text"
      fi
      if ! mdir -i ${target_disk}-part1 ::/EFI/BOOT/BOOTX64.EFI | grep --quiet BOOTX64; then
        error_report "no BOOTX64.EFI on the shared EFI system partition"
      fi
      if ${cymenixos} install --plan ${target.generation}; then
        report "foreign partitions kept"
      else
        error_report "plan status $?"
      fi
    '';
  };
  preservation_invocation =
    process.invocation "${preservation_probe}/bin/preservation-probe"
      [ ];
  preservation_step = process.step "preservation" preservation_invocation { };
  installer_flavor = removeAttrs machine_run.console_flavor [ "session" ] // {
    services.programs.preservation = {
      adapter = "plan";
      output = "console";
      steps = [ preservation_step ];
      handoff = rest_invocation;
      rescue = rest_invocation;
    };
  };
  installer = platform.machine {
    inherit (machine_run) system;
    flavors = {
      default_flavor = "console";
      console = installer_flavor;
    };
  };
  target_boot = {
    attachment = "blank_disks";
    boot_source = "uefi";
    success_report = "cymenixos login:";
  };
in
machine_run.gate {
  name = "storage_preservation";
  machine = installer;
  report_tag = "storage_preservation";
  blank_disks = [
    {
      role = "target";
      serial = target_serial;
      size = "4G";
    }
  ];
  boot_report = "probe: installer ready";
  success_report = "probe: foreign partitions kept";
  probe_bound_seconds = 300;
  subsequent_boots = [ target_boot ];
}
