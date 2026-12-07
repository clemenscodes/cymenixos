{
  closureInfo,
  core,
  coreutils,
  gnugrep,
  lib,
  emulation,
  nix,
  platform,
  util-linux,
  writeShellApplication,
  zfs,
}:
{
  disk_count,
  layout,
  encryption ? false,
}:
let
  inherit (builtins) genList listToAttrs;
  inherit (core) authentication process;
  inherit (lib) optionalAttrs optionalString;
  inherit (emulation) report_program rest_invocation;
  name = "zfs_installation_${toString disk_count}${optionalString encryption "_encrypted"}";
  passphrase = "test-passphrase";
  vault_encryption = optionalAttrs encryption { encryption = "ciphertext"; };
  unlocking = optionalAttrs encryption {
    unlocking = {
      adapter = "cryptsetup";
      factors.phrase.adapter = "passphrase";
      policy = authentication.factor "phrase";
    };
  };
  role = ordinal: "disk${toString ordinal}";
  serial = ordinal: "cymenixos-disk${toString ordinal}";
  ordinals = genList (index: index + 1) disk_count;
  roles = map role ordinals;
  disk_entry = ordinal: {
    name = role ordinal;
    value.serial = serial ordinal;
  };
  dataset = mount_point: extra: {
    filesystem = {
      adapter = "zfs";
      inherit mount_point;
    }
    // extra;
  };
  target_system = {
    users.adapter = "account_database";
    hardware = {
      disks = listToAttrs (map disk_entry ordinals);
      firmware.platform.adapter = "uefi";
      processor.adapter = "amd";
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
        partition = "vault";
        volume = "root";
      };
      pools.system = {
        adapter = "gpt";
        firmware.adapter = "uefi";
        disks = roles;
        partitions = {
          boot = {
            position = 1;
            size = "1G";
            subpool = {
              adapter = "lvm";
              name = "boot";
              volumes = {
                boot = {
                  size = "512M";
                  filesystem = {
                    adapter = "ext4";
                    mount_point = "/boot";
                  };
                };
              };
            };
          };
          vault = vault_encryption // {
            position = 2;
            subpool = {
              adapter = "zfs";
              name = "vault";
              adapters.zfs = { inherit layout; };
              volumes = {
                root.filesystem = {
                  adapter = "zfs";
                  adapters.zfs.lifetime = "start";
                };
                nix = dataset "/nix" { };
                persist = dataset "/persist" { };
              };
            };
          };
        };
      };
      disks.adapter = "device";
    }
    // unlocking;
  };
  encryption_check = optionalString encryption ''
    member_count=$(zpool status -P vault | grep --count "/dev/mapper/system-vault")
    if [ "$member_count" -ne ${toString disk_count} ]; then
      error_report "the pool vault has $member_count members on LUKS, not ${toString disk_count}"
    fi
  '';
  layout_check = lib.optionalString (layout != null) ''
    if ! zpool list -v -H vault | grep --quiet "^[[:space:]]*${layout}-0"; then
      error_report "the pool vault has no vdev ${layout}"
    fi
  '';
  marker_probe = writeShellApplication {
    name = "marker-probe";
    runtimeInputs = [
      coreutils
      gnugrep
      zfs
    ];
    text = ''
      report() {
        ${report_program} "probe: $1"
      }
      error_report() {
        ${report_program} "error: probe: $1"
        exit 1
      }
      ${layout_check}${encryption_check}if [ -e /persist/marker ]; then
        if [ -e /marker ]; then
          error_report "the root kept /marker across a start"
        fi
        report "the root renewed and the persistent dataset kept its file"
      else
        echo kept > /persist/marker
        echo gone > /marker
        sync
        report "markers written"
      fi
    '';
  };
  marker_invocation = process.invocation "${marker_probe}/bin/marker-probe" [ ];
  marker_step = process.step "marker" marker_invocation { };
  target_flavor = lib.recursiveUpdate emulation.console_flavor {
    base.userland.adapter = "busybox";
    services.programs.marker = {
      adapter = "plan";
      output = "console";
      steps = [ marker_step ];
      handoff = rest_invocation;
      rescue = rest_invocation;
    };
  };
  target = platform.machine {
    system = target_system;
    flavors = {
      default_flavor = "console";
      console = target_flavor;
    };
  };
  cymenixos = "${platform.packages.cymenixos}/bin/cymenixos";
  target_generation = builtins.seq (emulation.machine_outcome target) target.generation;
  closure = closureInfo { rootPaths = [ target_generation ]; };
  installation_probe = writeShellApplication {
    name = "zfs-installation-probe";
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
        exit 1
      }
      report "installer ready"
      printf '%s' ${lib.escapeShellArg passphrase} > /run/passphrase
      if ! ${cymenixos} install ${target_generation} --closure ${closure} \
        --passphrase-file /run/passphrase; then
        error_report "install status $?"
      fi
      if ! ${cymenixos} install --plan ${target_generation} --passphrase-file /run/passphrase; then
        error_report "plan after the install status $?"
      fi
      report "installed onto ${toString disk_count} disks"
    '';
  };
  installation_invocation =
    process.invocation "${installation_probe}/bin/zfs-installation-probe"
      [ ];
  installation_step = process.step "installation" installation_invocation { };
  installer_flavor = removeAttrs emulation.console_flavor [ "session" ] // {
    services.programs.installation = {
      adapter = "plan";
      output = "console";
      steps = [ installation_step ];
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
  blank_disk = ordinal: {
    role = role ordinal;
    serial = serial ordinal;
    size = "4G";
  };
  target_boot =
    success_report:
    {
      attachment = "blank_disks";
      boot_source = "uefi";
      inherit success_report;
      error_reports = [ "error: cymenixos: " ];
      console_inputs = lib.optional encryption {
        prompt = "Enter passphrase for";
        text = passphrase;
        concealment = true;
      };
    }
    // optionalAttrs encryption {
      boot_report = "Enter passphrase for";
      probe_bound_seconds = 60;
    };
in
emulation.gate {
  inherit name;
  machine = installer;
  report_tag = name;
  memory = "2048";
  blank_disks = map blank_disk ordinals;
  boot_report = "probe: installer ready";
  success_report = "probe: installed onto ${toString disk_count} disks";
  error_reports = [ "error: cymenixos: " ];
  probe_bound_seconds = 300;
  subsequent_boots = [
    (target_boot "probe: markers written")
    (target_boot "probe: the root renewed and the persistent dataset kept its file")
  ];
}
