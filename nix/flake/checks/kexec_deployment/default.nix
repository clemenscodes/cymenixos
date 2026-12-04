{
  closureInfo,
  core,
  lib,
  machine_run,
  openssh,
  platform,
  writeShellScript,
  writeText,
}:
let
  inherit (core) authentication;
  board_platform = platform.extension [ ./src/adapter ];
  target_serial = "cymenixos-target";
  passphrase = "test-passphrase";
  forwarded_port = "2222";
  access_key = builtins.readFile ./foreign_code/access_key.pub;
  remote_flavor = lib.recursiveUpdate machine_run.console_flavor {
    network = {
      connection.adapter = "udhcpc";
      remote.shell = {
        adapter = "dropbear";
        authorized_keys.root = [ access_key ];
      };
    };
  };
  source = platform.machine {
    inherit (machine_run) system;
    flavors = {
      default_flavor = "console";
      console = remote_flavor;
    };
  };
  memory_system = {
    users.adapter = "account_database";
    hardware = {
      disks.memory.serial = "cymenixos-memory";
      firmware.platform.adapter = "bios";
      processor.adapter = "amd";
    };
    startup.bootloader.adapter = "grub_bios";
    storage = {
      adapter = "linux";
      root = {
        pool = "system";
        partition = "root";
      };
      pools.system = {
        adapter = "memory";
        disks = [ "memory" ];
        partitions.root = {
          position = 1;
          filesystem.adapter = "squashfs";
        };
      };
      disks.adapter = "memory_image";
    };
  };
  memory_machine = platform.machine {
    system = memory_system;
    flavors = {
      default_flavor = "console";
      console = lib.recursiveUpdate remote_flavor {
        package_store.adapter = "nix";
        security.authorization.adapter = "polkit";
        services.message_bus.adapter = "dbus";
      };
    };
  };
  memory_image = machine_run.disk_image (
    builtins.seq (machine_run.machine_outcome memory_machine) memory_machine
  );
  target_system = {
    users.adapter = "account_database";
    hardware = {
      disks.target.serial = target_serial;
      firmware.platform.adapter = "bios";
      processor.adapter = "amd";
      model.adapter = "wired_board";
    };
    startup.bootloader = {
      adapter = "grub_bios";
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
        firmware.adapter = "bios";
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
        };
      };
      disks.adapter = "device";
    };
  };
  target = board_platform.machine {
    system = target_system;
    flavors = {
      default_flavor = "console";
      console = lib.recursiveUpdate machine_run.console_flavor {
        base.userland.adapter = "busybox";
      };
    };
  };
  target_generation = builtins.seq (machine_run.machine_outcome target) target.generation;
  closure = closureInfo { rootPaths = [ target_generation ]; };
  passphrase_file = writeText "passphrase" passphrase;
  ssh_configuration = writeText "ssh_config" ''
    Host 127.0.0.1
      IdentityFile ''${ACCESS_KEY}
      UserKnownHostsFile ''${KNOWN_HOSTS}
      StrictHostKeyChecking accept-new
  '';
  ssh_wrapper = writeShellScript "ssh" ''
    exec ${openssh}/bin/ssh -F ${ssh_configuration} "$@"
  '';
  cymenixos = "${platform.transition_program}/bin/cymenixos";
  deployment_command = ''
    mkdir --parents programs
    ln --symbolic --force ${ssh_wrapper} programs/ssh
    install --mode 0600 ${./foreign_code/access_key} access_key
    export ACCESS_KEY="$PWD/access_key" KNOWN_HOSTS="$PWD/known_hosts"
    attempt=0
    until programs/ssh -p ${forwarded_port} -o BatchMode=yes -o ConnectTimeout=5 \
      root@127.0.0.1 true; do
      attempt=$((attempt + 1))
      if [ "$attempt" -ge 60 ]; then
        exit 1
      fi
      sleep 2
    done
    PATH="$PWD/programs:$PATH" ${cymenixos} deploy 127.0.0.1 ${target_generation} \
      --port ${forwarded_port} --image ${memory_image}/memory.tar --closure ${closure} \
      --overwrite ${target_serial} --passphrase-file ${passphrase_file}
  '';
  unlock_command = ''
    printf '%s\n' ${lib.escapeShellArg passphrase} | ${openssh}/bin/ssh -i "$PWD/access_key" \
      -p ${forwarded_port} -o StrictHostKeyChecking=no -o UserKnownHostsFile=target_hosts \
      -o ConnectTimeout=5 -o ConnectionAttempts=20 root@127.0.0.1 /bin/unlock
  '';
  network_arguments = lib.concatStringsSep " " [
    "-netdev user,id=network,hostfwd=tcp:127.0.0.1:${forwarded_port}-:22"
    "-device e1000,netdev=network"
  ];
in
machine_run.gate {
  name = "kexec_deployment";
  machine = source;
  report_tag = "kexec_deployment";
  memory = "4096";
  display_arguments = network_arguments;
  blank_disks = [
    {
      role = "target";
      serial = target_serial;
      size = "4G";
    }
  ];
  boot_report = "cymenixos login:";
  host_inputs = [
    {
      prompt = "cymenixos login:";
      command = deployment_command;
    }
  ];
  success_report = "reboot: Restarting system";
  error_reports = [ "error: cymenixos: " ];
  probe_bound_seconds = 600;
  subsequent_boots = [
    {
      attachment = "blank_disks";
      boot_source = "disk";
      boot_report = "Enter passphrase for";
      probe_bound_seconds = 120;
      host_inputs = [
        {
          prompt = "Enter passphrase for";
          command = unlock_command;
        }
      ];
      success_report = "cymenixos login:";
    }
  ];
}
