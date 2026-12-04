{
  closureInfo,
  core,
  coreutils,
  gnugrep,
  lib,
  machine_run,
  nix,
  platform,
  runCommand,
  util-linux,
  writeShellApplication,
}:
let
  inherit (core) process;
  inherit (machine_run) report_program rest_invocation;
  board_platform = platform.extension [ ./src/adapter ];
  target_serial = "cymenixos-target";
  padding =
    name: mebibytes:
    runCommand "padding-${name}" { } ''
      head --bytes ${toString mebibytes}M /dev/urandom > "$out"
    '';
  target_system = padding_file: {
    users.adapter = "account_database";
    hardware = {
      disks.target.serial = target_serial;
      firmware.platform.adapter = "uefi";
      processor.adapter = "amd";
      model = {
        adapter = "padded_board";
        adapters.padded_board.padding = "${padding_file}";
      };
    };
    startup.bootloader = {
      adapter = "grub_efi";
      menu.timeout = 0;
      files = {
        mount_point = "/boot";
        retention = 1;
      };
    };
    storage = {
      adapter = "linux";
      root = {
        pool = "system";
        partition = "root";
      };
      pools.system = {
        adapter = "gpt";
        firmware.adapter = "uefi";
        disks = [ "target" ];
        partitions = {
          boot = {
            position = 1;
            size = "1G";
            subpool = {
              adapter = "lvm";
              name = "boot";
              volumes.boot = {
                size = "256M";
                growth = {
                  reserve = "16M";
                  step = "128M";
                  limit = "512M";
                };
                filesystem = {
                  adapter = "ext4";
                  mount_point = "/boot";
                };
              };
            };
          };
          root = {
            position = 2;
            filesystem.adapter = "ext4";
          };
        };
      };
      disks.adapter = "device";
    };
  };
  target_flavor =
    extra:
    lib.recursiveUpdate machine_run.console_flavor (
      {
        base.userland.adapter = "busybox";
      }
      // extra
    );
  generation =
    name: mebibytes:
    (board_platform.machine {
      system = target_system (padding name mebibytes);
      flavors = {
        default_flavor = "console";
        console = target_flavor { };
      };
    }).generation;
  second = generation "second" 200;
  third = generation "third" 200;
  fourth = generation "fourth" 200;
  oversized = generation "oversized" 600;
  cymenixos = "${platform.transition_program}/bin/cymenixos";
  growth_probe = writeShellApplication {
    name = "growth-probe";
    runtimeInputs = [
      coreutils
      gnugrep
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
      volume_bytes() {
        blockdev --getsize64 /dev/mapper/boot-boot
      }
      initial_bytes=$(volume_bytes)
      if ! ${cymenixos} boot ${second}; then
        error_report "boot of the second generation failed"
      fi
      second_bytes=$(volume_bytes)
      if [ "$second_bytes" -le "$initial_bytes" ]; then
        error_report "the boot volume kept $second_bytes bytes after the second generation"
      fi
      report "the boot volume grew from $initial_bytes to $second_bytes bytes"
      if ! ${cymenixos} boot ${third}; then
        error_report "boot of the third generation failed"
      fi
      limit_bytes=$((512 * 1048576))
      if [ "$(volume_bytes)" -ne "$limit_bytes" ]; then
        error_report "the boot volume has $(volume_bytes) bytes, not its limit"
      fi
      report "the boot volume reached its limit"
      if ! ${cymenixos} boot ${fourth}; then
        error_report "boot of the fourth generation failed"
      fi
      if grep --quiet --fixed-strings ${baseNameOf second} /boot/grub/grub.cfg; then
        error_report "the menu still offers the second generation"
      fi
      if ! grep --quiet --fixed-strings ${baseNameOf fourth} /boot/grub/grub.cfg; then
        error_report "the menu lacks the fourth generation"
      fi
      report "the oldest generations left the menu and the boot volume"
      menu_before=$(sha256sum /boot/grub/grub.cfg)
      files_before=$(ls /boot/cymenixos/files)
      if ${cymenixos} boot ${oversized}; then
        error_report "the boot of a generation larger than the limit was accepted"
      fi
      if [ "$(sha256sum /boot/grub/grub.cfg)" != "$menu_before" ]; then
        error_report "the refused boot changed the menu"
      fi
      if [ "$(ls /boot/cymenixos/files)" != "$files_before" ]; then
        error_report "the refused boot changed the boot files"
      fi
      report "the boot volume never filled up"
    '';
  };
  growth_invocation = process.invocation "${growth_probe}/bin/growth-probe" [ ];
  growth_step = process.step "growth" growth_invocation { };
  first = board_platform.machine {
    system = target_system (padding "first" 16);
    flavors = {
      default_flavor = "console";
      console = target_flavor {
        services.programs.growth = {
          adapter = "plan";
          output = "console";
          steps = [ growth_step ];
          handoff = rest_invocation;
          rescue = rest_invocation;
        };
      };
    };
  };
  first_generation = builtins.seq (machine_run.machine_outcome first) first.generation;
  closure = closureInfo { rootPaths = [ first_generation ]; };
  installation_probe = writeShellApplication {
    name = "boot-growth-installation";
    runtimeInputs = [
      coreutils
      nix
      util-linux
    ];
    text = ''
      ${report_program} "probe: installer ready"
      if ! ${cymenixos} install ${first_generation} --closure ${closure}; then
        ${report_program} "error: probe: install status $?"
        exit 1
      fi
      ${report_program} "probe: installed"
    '';
  };
  installation_invocation =
    process.invocation "${installation_probe}/bin/boot-growth-installation"
      [ ];
  installation_step = process.step "installation" installation_invocation { };
  installer_flavor = removeAttrs machine_run.console_flavor [ "session" ] // {
    services.programs.installation = {
      adapter = "plan";
      output = "console";
      steps = [ installation_step ];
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
in
machine_run.gate {
  name = "boot_growth";
  machine = installer;
  report_tag = "boot_growth";
  memory = "2048";
  blank_disks = [
    {
      role = "target";
      serial = target_serial;
      size = "6G";
    }
  ];
  boot_report = "probe: installer ready";
  success_report = "probe: installed";
  error_reports = [ "error: cymenixos: " ];
  probe_bound_seconds = 600;
  subsequent_boots = [
    {
      attachment = "blank_disks";
      boot_source = "uefi";
      boot_report = "cymenixos login:";
      success_report = "probe: the boot volume never filled up";
      error_exemptions = [ "boot files need" ];
      probe_bound_seconds = 300;
    }
  ];
}
