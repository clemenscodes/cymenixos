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
  inherit (emulation) report_program rest_invocation;
  target_serial = "cymenixos-target";
  neighbour_serial = "cymenixos-neighbour";
  neighbour_disk = "/dev/disk/by-id/virtio-${neighbour_serial}";
  data_type = "EBD0A0A2-B9E5-4433-87C0-68B6B72699C7";
  passphrase = "test-passphrase";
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
      disks = {
        target.serial = target_serial;
        neighbour.serial = neighbour_serial;
      };
      firmware.platform.adapter = "uefi";
      processor.adapter = "amd";
      model.adapter = "nvme_board";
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
        factors.phrase.adapter = "passphrase";
        policy = authentication.factor "phrase";
      };
      disks.adapter = "device";
    };
  };
  target_flavor = lib.recursiveUpdate emulation.console_flavor {
    base.userland.adapter = "busybox";
  };
  board_platform = platform.extension [ ./src/adapter ];
  target = board_platform.machine {
    system = target_system;
    flavors = {
      default_flavor = "console";
      console = target_flavor;
    };
  };
  cymenixos = "${platform.packages.cymenixos}/bin/cymenixos";
  closure = closureInfo { rootPaths = [ target.generation ]; };
  nvme_probe = writeShellApplication {
    name = "nvme-probe";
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
      neighbour_digest() {
        sha256sum < ${neighbour_disk} | cut --delimiter " " --fields 1
      }
      report "installer ready"
      target_links=(/dev/disk/by-id/nvme-*${target_serial})
      if [ ! -b "''${target_links[0]}" ]; then
        error_report "no link of NVMe ends in ${target_serial}"
      fi
      report "target at ''${target_links[0]}"
      sector_size=$(blockdev --getss "''${target_links[0]}")
      if [ "$sector_size" -ne 4096 ]; then
        error_report "target sector size $sector_size, not 4096"
      fi
      sfdisk --quiet ${neighbour_disk} <<'TABLE'
      label: gpt
      start=2048, size=65536, type=${data_type}, name=Neighbour
      TABLE
      install --directory --mode=0700 /run/neighbour
      echo "neighbour" > /run/neighbour/marker
      mke2fs -q -t ext4 -d /run/neighbour ${neighbour_disk}-part1
      former_digest=$(neighbour_digest)
      printf '%s' ${lib.escapeShellArg passphrase} > /run/passphrase
      if ${cymenixos} install ${target.generation} --closure ${closure} \
        --passphrase-file /run/passphrase; then
        report "installed"
      else
        error_report "install status $?"
      fi
      if ! ${cymenixos} install --plan ${target.generation}; then
        error_report "plan after the install status $?"
      fi
      if [ "$(neighbour_digest)" != "$former_digest" ]; then
        error_report "the neighbour disk changed"
      fi
      report "neighbour disk kept"
    '';
  };
  nvme_invocation = process.invocation "${nvme_probe}/bin/nvme-probe" [ ];
  nvme_step = process.step "nvme" nvme_invocation { };
  installer_flavor = removeAttrs emulation.console_flavor [ "session" ] // {
    services.programs.nvme = {
      adapter = "plan";
      output = "console";
      steps = [ nvme_step ];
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
        prompt = "Enter passphrase for";
        text = passphrase;
        concealment = true;
      }
    ];
    success_report = "cymenixos login:";
  };
in
emulation.gate {
  name = "nvme_installation";
  machine = installer;
  report_tag = "nvme_installation";
  blank_disks = [
    {
      role = "target";
      serial = target_serial;
      size = "4G";
      controller = "nvme";
      sector_size = 4096;
    }
    {
      role = "neighbour";
      serial = neighbour_serial;
      size = "64M";
    }
  ];
  boot_report = "probe: installer ready";
  success_report = "probe: neighbour disk kept";
  probe_bound_seconds = 300;
  subsequent_boots = [ target_boot ];
}
