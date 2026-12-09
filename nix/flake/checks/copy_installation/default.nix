{
  closureInfo,
  core,
  coreutils,
  emulation,
  lib,
  nix,
  platform,
  util-linux,
  writeShellApplication,
}:
let
  inherit (core) process;
  inherit (emulation) report_program rest_invocation;
  target_serial = "cymenixos-target";
  kept_path = "/home/owner/kept/repository";
  target_system = {
    users = {
      adapter = "account_database";
      accounts.owner = { };
    };
    hardware = {
      disks.target.serial = target_serial;
      firmware.platform.adapter = "uefi";
      processor.adapter = "amd";
      model.adapter = "wired_board";
    };
    startup.bootloader = {
      adapter = "grub_efi";
      menu.timeout = 0;
      files.mount_point = "/boot";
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
        partitions.boot = {
          position = 1;
          size = "512M";
          filesystem = {
            adapter = "ext4";
            mount_point = "/boot";
          };
        };
        partitions.root = {
          position = 2;
          filesystem = {
            adapter = "btrfs";
            adapters.btrfs.subvolumes = {
              root = {
                mount_point = "/";
                lifetime = "start";
              };
              persist.mount_point = "/persist";
              nix.mount_point = "/nix";
            };
          };
        };
      };
      persistence = {
        adapter = "bind_mount";
        directories = [
          {
            path = "/home/owner/kept";
            mode = "0700";
            owner = "owner";
          }
        ];
        location = {
          pool = "system";
          partition = "root";
          subvolume = "persist";
        };
      };
      disks.adapter = "device";
    };
  };
  kept_probe = writeShellApplication {
    name = "kept-probe";
    runtimeInputs = [ coreutils ];
    text = ''
      backing=/persist${kept_path}
      if [ ! -f "$backing/.git/HEAD" ]; then
        ${report_program} "error: probe: $backing has no .git"
        exit 1
      fi
      if [ ! -f ${kept_path}/file ]; then
        ${report_program} "error: probe: ${kept_path} shows no copy"
        exit 1
      fi
      owner=$(stat --format %U:%G ${kept_path}/.git/HEAD)
      if [ "$owner" != owner:owner ]; then
        ${report_program} "error: probe: the copy belongs to $owner"
        exit 1
      fi
      ${report_program} "probe: copy kept"
    '';
  };
  kept_step = process.step "kept" (process.invocation
    "${kept_probe}/bin/kept-probe"
    [ ]
  ) { };
  target_flavor = lib.recursiveUpdate emulation.console_flavor {
    base.userland.adapter = "busybox";
    services.programs.kept = {
      adapter = "plan";
      output = "console";
      steps = [ kept_step ];
      handoff = rest_invocation;
      rescue = rest_invocation;
    };
  };
  board_platform = platform.extension [ ../remote_unlock/src/adapter ];
  target = board_platform.machine {
    system = target_system;
    flavors = {
      default_flavor = "console";
      console = target_flavor;
    };
  };
  target_generation = builtins.seq (emulation.machine_outcome target) target.generation;
  cymenixos = "${platform.packages.cymenixos}/bin/cymenixos";
  closure = closureInfo { rootPaths = [ target_generation ]; };
  installation_probe = writeShellApplication {
    name = "copy-installation";
    runtimeInputs = [
      coreutils
      nix
      util-linux
    ];
    text = ''
      ${report_program} "probe: installer ready"
      mkdir --parents /run/source/repository/.git
      printf 'ref: refs/heads/main\n' > /run/source/repository/.git/HEAD
      printf 'content\n' > /run/source/repository/file
      chown --recursive 1000:100 /run/source/repository
      if ! ${cymenixos} install ${target_generation} --closure ${closure} \
        --copy /run/source/repository:${kept_path}; then
        ${report_program} "error: probe: install status $?"
        exit 1
      fi
      ${report_program} "probe: installed"
    '';
  };
  installation_step = process.step "installation" (process.invocation
    "${installation_probe}/bin/copy-installation"
    [ ]
  ) { };
  installer = platform.machine {
    inherit (emulation) system;
    flavors = {
      default_flavor = "console";
      console = removeAttrs emulation.console_flavor [ "session" ] // {
        services.programs.installation = {
          adapter = "plan";
          output = "console";
          steps = [ installation_step ];
          handoff = rest_invocation;
          rescue = rest_invocation;
        };
      };
    };
  };
in
emulation.gate {
  name = "copy_installation";
  machine = installer;
  report_tag = "copy_installation";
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
  probe_bound_seconds = 300;
  subsequent_boots = [
    {
      attachment = "blank_disks";
      boot_source = "uefi";
      probe_bound_seconds = 120;
      success_report = "probe: copy kept";
    }
  ];
}
