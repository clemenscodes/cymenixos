{
  closureInfo,
  core,
  coreutils,
  lib,
  nix,
  machine_run,
  platform,
  util-linux,
  writeShellApplication,
}:
let
  inherit (core) authentication process;
  inherit (machine_run) report_program rest_invocation;
  target_serial = "cymenixos-target";
  target_disk = "/dev/disk/by-id/virtio-${target_serial}";
  key_source = "/var/lib/unlocking/key";
  state_file_system = {
    adapter = "btrfs";
    adapters.btrfs.subvolumes = {
      home.mount_point = "/home";
      persistent.mount_point = "/persistent";
    };
  };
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
        firmware.adapter = "uefi";
        disks = [ "target" ];
        partitions = {
          vault = {
            position = 1;
            size = "320M";
            encryption = "ciphertext";
            subpool = {
              adapter = "lvm";
              name = "vault";
              volumes.state.filesystem = state_file_system;
            };
          };
          root = {
            position = 2;
            filesystem.adapter = "ext4";
          };
        };
      };
      unlocking = {
        adapter = "cryptsetup";
        factors.machine = {
          adapter = "key_file";
          adapters.key_file = {
            path = "/unlocking/key";
            source = key_source;
          };
        };
        policy = authentication.factor "machine";
      };
      swap = {
        adapter = "linux";
        file = {
          path = "/swapfile";
          size = "32M";
        };
      };
      persistence = {
        adapter = "bind_mount";
        location = {
          pool = "system";
          partition = "vault";
          volume = "state";
          subvolume = "persistent";
        };
        directories = [ { path = "/var/lib/installation"; } ];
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
  installation_probe = writeShellApplication {
    name = "installation-probe";
    runtimeInputs = [
      coreutils
      nix
      util-linux
    ];
    text = ''
      report() {
        ${report_program} "probe: $1"
      }
      error_report() {
        ${report_program} "error: probe: $1"
      }
      report "installer ready"
      if [ ! -b ${target_disk}-part3 ]; then
        ${cymenixos} install ${target.generation} --closure ${closure}
        report "installed"
        exit 0
      fi
      install --directory --mode=0700 /run/target-root /run/target-key
      mount --read-only ${target_disk}-part3 /run/target-root
      cp /run/target-root${key_source} /run/target-key/key
      umount /run/target-root
      if ${cymenixos} install --plan ${target.generation} --key-file /run/target-key/key; then
        report "plan nothing to do"
      else
        error_report "plan status $?"
        exit 1
      fi
      identifier=$(cat /proc/sys/kernel/random/uuid)
      sfdisk --quiet --part-uuid ${target_disk} 1 "$identifier"
      if ${cymenixos} install ${target.generation} --key-file /run/target-key/key; then
        error_report "install accepted a contradiction"
        exit 1
      else
        installation_status=$?
      fi
      table_text=$(sfdisk --part-uuid ${target_disk} 1)
      table_identifier="''${table_text,,}"
      if [ "$installation_status" -ne 5 ] || [ "$table_identifier" != "$identifier" ]; then
        error_report "install status $installation_status, partition $table_identifier"
        exit 1
      fi
      report "install refused contradiction"
    '';
  };
  installation_invocation =
    process.invocation "${installation_probe}/bin/installation-probe"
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
{
  inherit installer;
  blank_disks = [
    {
      role = "target";
      serial = target_serial;
      size = "4G";
    }
  ];
  installation_boot = {
    boot_report = "probe: installer ready";
    success_report = "probe: installed";
    probe_bound_seconds = 300;
  };
}
