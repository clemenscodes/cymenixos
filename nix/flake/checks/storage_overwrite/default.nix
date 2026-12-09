{
  closureInfo,
  core,
  coreutils,
  e2fsprogs,
  lib,
  emulation,
  nix,
  platform,
  util-linux,
  writeShellApplication,
}:
let
  inherit (core) authentication process;
  first_passphrase = "first-passphrase";
  second_passphrase = "second-passphrase";
  inherit (emulation) report_program rest_invocation;
  target_serial = "cymenixos-target";
  target_disk = "/dev/disk/by-id/virtio-${target_serial}";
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
          root = {
            position = 1;
            size = "2G";
            filesystem.adapter = "ext4";
          };
          vault = {
            position = 2;
            encryption = "ciphertext";
            filesystem = {
              adapter = "ext4";
              mount_point = "/vault";
            };
          };
        };
      };
      unlocking = {
        adapter = "cryptsetup";
        factors.phrase.adapter = "passphrase";
        policy = authentication.factor "phrase";
      };
      disks.adapter = "device";
    };
  };
  target_flavor = lib.recursiveUpdate emulation.console_flavor {
    base.userland.adapter = "busybox";
  };
  target = platform.machine {
    system = target_system;
    flavors = {
      default_flavor = "console";
      console = target_flavor;
    };
  };
  cymenixos = "${platform.packages.cymenixos}/bin/cymenixos";
  closure = closureInfo { rootPaths = [ target.generation ]; };
  overwrite_probe = writeShellApplication {
    name = "overwrite-probe";
    runtimeInputs = [
      coreutils
      e2fsprogs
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
      expect_status() {
        local expected_status="$1"
        local subject="$2"
        shift 2
        if "$@"; then
          request_status=0
        else
          request_status=$?
        fi
        if [ "$request_status" -ne "$expected_status" ]; then
          error_report "$subject status $request_status, not $expected_status"
        fi
      }
      refusal() {
        printf 'no\n' | ${cymenixos} "$@"
      }
      marker_check() {
        local marker_text
        marker_text=$(debugfs -R "cat /marker" ${target_disk}-part1 2>&1 | tail --lines 1)
        if [ "$marker_text" != foreign ]; then
          error_report "foreign data $marker_text after $1"
        fi
      }
      report "installer ready"
      if [ -b ${target_disk}-part2 ]; then
        exit 0
      fi
      sfdisk --quiet ${target_disk} <<'TABLE'
      label: gpt
      start=2048, size=409600, type=${data_type}, name=Foreign
      TABLE
      install --directory --mode=0700 /run/foreign
      echo "foreign" > /run/foreign/marker
      mke2fs -q -t ext4 -d /run/foreign ${target_disk}-part1
      report "foreign disk written"
      printf '%s' ${lib.escapeShellArg first_passphrase} > /run/first-passphrase
      printf '%s' ${lib.escapeShellArg second_passphrase} > /run/second-passphrase
      installation=(install ${target.generation} --closure ${closure}
        --passphrase-file /run/first-passphrase)
      expect_status 5 "plan" ${cymenixos} install --plan ${target.generation}
      expect_status 5 "install without consent" refusal "''${installation[@]}"
      marker_check "an install without consent"
      expect_status 5 "install with another serial" refusal "''${installation[@]}" \
        --overwrite another-serial
      marker_check "an install with another serial"
      report "foreign disk kept without consent"
      expect_status 0 "install with consent" ${cymenixos} "''${installation[@]}" \
        --overwrite ${target_serial}
      expect_status 0 "plan after the overwrite" ${cymenixos} install --plan ${target.generation} \
        --passphrase-file /run/first-passphrase
      report "disk overwritten with consent"
      rekeying=(install ${target.generation} --closure ${closure}
        --passphrase-file /run/second-passphrase)
      expect_status 5 "install with another key without consent" refusal "''${rekeying[@]}"
      expect_status 0 "install with another key and consent" ${cymenixos} "''${rekeying[@]}" \
        --overwrite ${target_serial}
      expect_status 0 "plan with the other key" ${cymenixos} install --plan ${target.generation} \
        --passphrase-file /run/second-passphrase
      report "encryption of another key overwritten with consent"
    '';
  };
  overwrite_invocation =
    process.invocation "${overwrite_probe}/bin/overwrite-probe"
      [ ];
  overwrite_step = process.step "overwrite" overwrite_invocation { };
  installer_flavor = removeAttrs emulation.console_flavor [ "session" ] // {
    services.programs.overwrite = {
      adapter = "plan";
      output = "console";
      steps = [ overwrite_step ];
      handoff = rest_invocation;
      rescue = rest_invocation;
    };
  };
  installer = platform.machine {
    inherit (emulation) system;
    flavors = {
      default_flavor = "console";
      console = installer_flavor;
    };
  };
  target_boot = {
    attachment = "blank_disks";
    boot_source = "uefi";
    console_inputs = [
      {
        prompt = "Enter passphrase for";
        text = second_passphrase;
        concealment = true;
      }
    ];
    success_report = "cymenixos login:";
  };
in
emulation.gate {
  name = "storage_overwrite";
  machine = installer;
  report_tag = "storage_overwrite";
  blank_disks = [
    {
      role = "target";
      serial = target_serial;
      size = "4G";
    }
  ];
  boot_report = "probe: installer ready";
  success_report = "probe: encryption of another key overwritten with consent";
  probe_bound_seconds = 300;
  subsequent_boots = [ target_boot ];
}
