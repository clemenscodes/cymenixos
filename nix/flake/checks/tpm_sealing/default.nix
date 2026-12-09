{
  callPackage,
  closureInfo,
  core,
  coreutils,
  emulation,
  gawk,
  gnused,
  lib,
  nix,
  openssh,
  platform,
  util-linux,
  writeShellApplication,
}:
let
  inherit (core) authentication process;
  inherit (emulation) report_program rest_invocation;
  secrets = callPackage ../kexec_deployment/secrets { };
  access_key = builtins.readFile ../remote_unlock/foreign_code/access_key.pub;
  target_serial = "cymenixos-target";
  passphrase = "test-passphrase";
  forwarded_port = "2222";
  host_key_path = "/var/lib/endpoint/host_key";
  uefi_hardware = {
    firmware.platform.adapter = "uefi";
    processor.adapter = "amd";
    model.adapter = "wired_board";
  };
  target_system = {
    users.adapter = "account_database";
    hardware = uefi_hardware // {
      disks.target.serial = target_serial;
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
        partitions = {
          boot = {
            position = 1;
            size = "512M";
            filesystem = {
              adapter = "ext4";
              mount_point = "/boot";
            };
          };
          root = {
            position = 2;
            encryption = "ciphertext";
            filesystem.adapter = "ext4";
          };
        };
      };
      unlocking = {
        adapter = "cryptsetup";
        factors.phrase.adapter = "passphrase";
        policy = authentication.factor "phrase";
        endpoint = {
          adapter = "dropbear";
          authorized_keys = [ access_key ];
          host_key_source = host_key_path;
          host_key_store = "trusted_platform_module";
        };
      };
      disks.adapter = "device";
    };
  };
  system_partition_type = "c12a7328-f81f-11d2-ba4b-00a0c93ec93b";
  alteration_probe = writeShellApplication {
    name = "initramfs-alteration";
    runtimeInputs = [
      coreutils
      gawk
      gnused
      util-linux
    ];
    text = ''
      marker=/var/lib/endpoint/altered
      if [ -e "$marker" ]; then
        exit 0
      fi
      partition=$(lsblk --noheadings --raw --paths --output PATH,PARTTYPE |
        awk '$2 == "${system_partition_type}" { print $1 }')
      loader=/run/system_partition/EFI/BOOT/BOOTX64.EFI
      mkdir --parents /run/system_partition
      mount "$partition" /run/system_partition
      truncate --size 0 "$loader"
      umount /run/system_partition
      generation=$(readlink /run/cymenixos/generation)
      if ! ${cymenixos} boot "''${generation%%/flavors/*}"; then
        ${report_program} "error: probe: boot status $?"
        exit 1
      fi
      mount "$partition" /run/system_partition
      if [ ! -s "$loader" ]; then
        ${report_program} "error: probe: the boot left GRUB empty on $partition"
        exit 1
      fi
      umount /run/system_partition
      ${report_program} "probe: boot code renewed"
      sed --quiet "s/.*if ! initrd \\([^;]*\\);.*/\\1/p" /boot/grub/grub.cfg |
        while read -r image; do
          ${report_program} "probe: before $(sha256sum "/boot$image")"
          head --bytes 4 /dev/zero >> "/boot$image"
          ${report_program} "probe: after $(sha256sum "/boot$image")"
        done
      touch "$marker"
      sync
      ${report_program} "probe: initramfs altered"
    '';
  };
  alteration_step = process.step "alteration" (process.invocation
    "${alteration_probe}/bin/initramfs-alteration"
    [ ]
  ) { };
  target_flavor = lib.recursiveUpdate emulation.console_flavor {
    base.userland.adapter = "busybox";
    security.secrets = {
      adapter = "sops";
      adapters.sops = {
        encrypted_file = "${secrets}/secrets.yaml";
        identities.decryption = "${secrets}/card_key.txt";
        provisions = [
          {
            name = "identities/endpoint";
            encrypted_file = "${secrets}/endpoint_key.age";
            path = host_key_path;
          }
        ];
        provisioning_identity = "${secrets}/card_key.txt";
      };
    };
    services.programs.alteration = {
      adapter = "plan";
      output = "console";
      steps = [ alteration_step ];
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
    name = "tpm-sealing-installation";
    runtimeInputs = [
      coreutils
      nix
      util-linux
    ];
    text = ''
      ${report_program} "probe: installer ready"
      printf '%s' ${lib.escapeShellArg passphrase} > /run/passphrase
      if ! ${cymenixos} install ${target_generation} --closure ${closure} \
        --passphrase-file /run/passphrase; then
        ${report_program} "error: probe: install status $?"
        exit 1
      fi
      ${report_program} "probe: installed"
    '';
  };
  installation_step = process.step "installation" (process.invocation
    "${installation_probe}/bin/tpm-sealing-installation"
    [ ]
  ) { };
  installer_system = lib.recursiveUpdate emulation.system {
    hardware.firmware.platform.adapter = "uefi";
    startup.bootloader.adapter = "grub_efi";
    storage.pools.system.firmware.adapter = "uefi";
  };
  installer = platform.machine {
    system = installer_system;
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
  unlock_command = ''
    install --mode 0600 ${../remote_unlock/foreign_code/access_key} access_key
    printf '[127.0.0.1]:${forwarded_port} %s\n' "$(cat ${secrets}/endpoint_key.pub)" \
      > endpoint_hosts
    attempt=0
    until printf '%s\n' ${lib.escapeShellArg passphrase} | ${openssh}/bin/ssh \
      -i "$PWD/access_key" -p ${forwarded_port} -o StrictHostKeyChecking=yes \
      -o UserKnownHostsFile=endpoint_hosts -o GlobalKnownHostsFile=none -o ConnectTimeout=5 \
      root@127.0.0.1 /bin/unlock; do
      attempt=$((attempt + 1))
      if [ "$attempt" -ge 30 ]; then
        tr -d "\r" < serial.log | grep -a -i -E "endpoint|tpm|nv|policy|error" >&2
        exit 1
      fi
      sleep 1
    done
  '';
  network_arguments = lib.concatStringsSep " " [
    "-netdev user,id=network,hostfwd=tcp:127.0.0.1:${forwarded_port}-:22"
    "-device e1000,netdev=network"
  ];
in
emulation.gate {
  name = "tpm_sealing";
  machine = installer;
  boot_source = "uefi";
  report_tag = "tpm_sealing";
  memory = "2048";
  trusted_platform_module = true;
  display_arguments = network_arguments;
  blank_disks = [
    {
      role = "target";
      serial = target_serial;
      size = "4G";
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
      boot_report = "Enter passphrase for";
      probe_bound_seconds = 180;
      host_inputs = [
        {
          prompt = "Enter passphrase for";
          command = unlock_command;
        }
      ];
      success_report = "probe: initramfs altered";
    }
    {
      attachment = "blank_disks";
      boot_source = "uefi";
      boot_report = "Enter passphrase for";
      probe_bound_seconds = 120;
      success_report = "the TPM releases no host key for this start";
    }
  ];
}
