{
  closureInfo,
  core,
  coreutils,
  cryptsetup,
  nix,
  lib,
  emulation,
  platform,
  util-linux,
  writeShellApplication,
}:
let
  inherit (core) authentication process;
  inherit (emulation) report_program rest_invocation;
  target_serial = "cymenixos-target";
  spare_serial = "cymenixos-spare";
  target_disk = "/dev/disk/by-id/virtio-${target_serial}";
  target_system =
    {
      data_size,
      spare_size,
      notes_format,
      secrets_encryption,
    }:
    {
      users.adapter = "account_database";
      hardware = {
        disks = {
          target.serial = target_serial;
          spare.serial = spare_serial;
        };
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
        pools = {
          system = {
            adapter = "gpt";
            disks = [ "target" ];
            firmware.adapter = "uefi";
            partitions = {
              root = {
                position = 1;
                size = "1200M";
                filesystem.adapter = "ext4";
              };
              data = {
                position = 2;
                size = data_size;
                encryption = "ciphertext";
                filesystem = {
                  adapter = "btrfs";
                  mount_point = "/data";
                };
              };
            };
          };
          spare = {
            adapter = "gpt";
            disks = [ "spare" ];
            partitions = {
              notes = {
                position = 1;
                size = "256M";
                filesystem = {
                  adapter = notes_format;
                  mount_point = "/notes";
                };
              };
              secrets = {
                position = 2;
                size = "256M";
                encryption = secrets_encryption;
                filesystem = {
                  adapter = "ext4";
                  mount_point = "/secrets";
                };
              };
              archive = {
                position = 3;
                size = spare_size;
                filesystem = {
                  adapter = "ext4";
                  mount_point = "/archive";
                };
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
  target_machine =
    sizes:
    platform.machine {
      system = target_system sizes;
      flavors = {
        default_flavor = "console";
        console = target_flavor;
      };
    };
  small_target = target_machine {
    data_size = "512M";
    spare_size = "512M";
    notes_format = "ext4";
    secrets_encryption = "plaintext";
  };
  large_target = target_machine {
    data_size = "1G";
    spare_size = "1G";
    notes_format = "btrfs";
    secrets_encryption = "ciphertext";
  };
  cymenixos = "${platform.packages.cymenixos}/bin/cymenixos";
  spare_disk = "/dev/disk/by-id/virtio-${spare_serial}";
  passphrase = "test-passphrase";
  key_file = "/run/passphrase";
  small_closure = closureInfo { rootPaths = [ small_target.generation ]; };
  large_closure = closureInfo { rootPaths = [ large_target.generation ]; };
  migration_probe = writeShellApplication {
    name = "migration-probe";
    runtimeInputs = [
      coreutils
      cryptsetup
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
      attach() {
        local device="$1"
        local directory="$2"
        install --directory --mode=0700 "$directory"
        mount "$device" "$directory"
      }
      size_check() {
        local directory="$1"
        local size_text
        size_text=$(df --output=size --block-size=1M "$directory" | tail --lines 1)
        if [ "$size_text" -lt 900 ]; then
          error_report "$directory $size_text MiB after migration"
        fi
        report "$directory $size_text MiB"
      }
      report "installer ready"
      if [ -b ${target_disk}-part2 ]; then
        exit 0
      fi
      printf '%s' ${lib.escapeShellArg passphrase} > ${key_file}
      ${cymenixos} install ${small_target.generation} --closure ${small_closure} \
        --passphrase-file ${key_file}
      report "installed"
      attach ${spare_disk}-part1 /run/check/notes
      echo "kept" > /run/check/notes/marker
      umount /run/check/notes
      attach ${spare_disk}-part2 /run/check/secrets
      echo "sealed" > /run/check/secrets/marker
      umount /run/check/secrets
      expect_status 7 "plan" ${cymenixos} migrate --plan ${large_target.generation} \
        --passphrase-file ${key_file}
      expect_status 7 "install" ${cymenixos} install ${large_target.generation} \
        --passphrase-file ${key_file}
      expect_status 2 "migrate without confirmation" \
        ${cymenixos} migrate ${large_target.generation} --passphrase-file ${key_file}
      expect_status 0 "migrate" ${cymenixos} migrate --confirmation ${large_target.generation} \
        --passphrase-file ${key_file}
      expect_status 0 "plan after migration" \
        ${cymenixos} install --plan ${large_target.generation} --passphrase-file ${key_file}
      DM_DISABLE_UDEV=1 cryptsetup open --key-file ${key_file} ${target_disk}-part3 check-data
      attach /dev/mapper/check-data /run/check/data
      size_check /run/check/data
      umount /run/check/data
      DM_DISABLE_UDEV=1 cryptsetup close check-data
      attach ${spare_disk}-part3 /run/check/archive
      size_check /run/check/archive
      umount /run/check/archive
      attach ${spare_disk}-part1 /run/check/notes
      notes_format=$(findmnt --noheadings --output FSTYPE /run/check/notes)
      notes_text=$(cat /run/check/notes/marker)
      umount /run/check/notes
      if [ "$notes_format" != btrfs ] || [ "$notes_text" != kept ]; then
        error_report "/notes $notes_format with $notes_text"
      fi
      report "/notes converted to btrfs"
      DM_DISABLE_UDEV=1 cryptsetup open --key-file ${key_file} ${spare_disk}-part2 check-secrets
      attach /dev/mapper/check-secrets /run/check/secrets
      secrets_text=$(cat /run/check/secrets/marker)
      umount /run/check/secrets
      DM_DISABLE_UDEV=1 cryptsetup close check-secrets
      if [ "$secrets_text" != sealed ]; then
        error_report "/secrets with $secrets_text"
      fi
      report "/secrets encrypted"
      ${cymenixos} install ${large_target.generation} --closure ${large_closure} \
        --passphrase-file ${key_file}
      report "migrated"
    '';
  };
  migration_invocation =
    process.invocation "${migration_probe}/bin/migration-probe"
      [ ];
  migration_step = process.step "migration" migration_invocation { };
  installer_flavor = removeAttrs emulation.console_flavor [ "session" ] // {
    services.programs.migration = {
      adapter = "plan";
      output = "console";
      steps = [ migration_step ];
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
    boot_report = "Enter passphrase for";
    probe_bound_seconds = 120;
    console_inputs = [
      {
        prompt = "Enter passphrase for spare-secrets";
        text = passphrase;
        concealment = true;
      }
      {
        prompt = "Enter passphrase for system-data";
        text = passphrase;
        concealment = true;
      }
    ];
    success_report = "cymenixos login:";
  };
in
emulation.gate {
  name = "storage_migration";
  machine = installer;
  report_tag = "storage_migration";
  blank_disks = [
    {
      role = "target";
      serial = target_serial;
      size = "4G";
    }
    {
      role = "spare";
      serial = spare_serial;
      size = "2G";
    }
  ];
  boot_report = "probe: installer ready";
  success_report = "probe: migrated";
  probe_bound_seconds = 300;
  subsequent_boots = [ target_boot ];
}
