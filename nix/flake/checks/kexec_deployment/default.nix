{
  callPackage,
  closureInfo,
  core,
  dropbear,
  lib,
  emulation,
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
  secrets = callPackage ./secrets { };
  endpoint_key = "/var/lib/endpoint/dropbear_host_key";
  remote_flavor = lib.recursiveUpdate emulation.console_flavor {
    network = {
      connection.adapter = "udhcpc";
      remote.shell = {
        adapter = "dropbear";
        authorized_keys.root = [ access_key ];
      };
    };
  };
  source = platform.machine {
    inherit (emulation) system;
    flavors = {
      default_flavor = "console";
      console = remote_flavor;
    };
  };
  memory_machine = platform.memory_machine {
    processor = "amd";
    authorized_keys = [ access_key ];
    terminals = [ "ttyS0" ];
    extension.virtualization.hardware.adapter = "qemu";
  };
  memory_image = platform.disk_image (
    builtins.seq (emulation.machine_outcome memory_machine) memory_machine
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
          host_key_source = endpoint_key;
        };
      };
      disks.adapter = "device";
    };
  };
  target = board_platform.machine {
    system = target_system;
    flavors = {
      default_flavor = "console";
      console = lib.recursiveUpdate emulation.console_flavor {
        base.userland.adapter = "busybox";
        inherit (remote_flavor) network;
        security.secrets = {
          adapter = "sops";
          adapters.sops = {
            encrypted_file = "${secrets}/secrets.yaml";
            identities.decryption = "${secrets}/card_key.txt";
            provisions = [
              {
                name = "identities/endpoint";
                encrypted_file = "${secrets}/endpoint_key.age";
                path = endpoint_key;
              }
            ];
            provisioning_identity = "${secrets}/card_key.txt";
          };
        };
      };
    };
  };
  target_generation = builtins.seq (emulation.machine_outcome target) target.generation;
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
  cymenixos = "${platform.packages.cymenixos}/bin/cymenixos";
  secret_target = "/var/lib/deployment/secret";
  secret_probe = lib.concatStringsSep " && " [
    "grep -qx deployment-secret ${secret_target}"
    "[ \"$(stat -c %a ${secret_target})\" = 400 ]"
    "echo probe: secret present > /dev/ttyS0"
  ];
  deployment_command = ''
    mkdir --parents programs
    ln --symbolic --force ${ssh_wrapper} programs/ssh
    ln --symbolic --force ${openssh}/bin/ssh-keyscan programs/ssh-keyscan
    install --mode 0600 ${./foreign_code/access_key} access_key
    export ACCESS_KEY="$PWD/access_key" KNOWN_HOSTS="$PWD/known_hosts"
    printf 'deployment-secret\n' > deployment_secret
    ${dropbear}/bin/dropbearkey -t ed25519 -f image_host_key > /dev/null
    attempt=0
    until programs/ssh -p ${forwarded_port} -o BatchMode=yes -o ConnectTimeout=5 \
      root@127.0.0.1 true; do
      attempt=$((attempt + 1))
      if [ "$attempt" -ge 60 ]; then
        exit 1
      fi
      sleep 2
    done
    socat "UNIX-LISTEN:$PWD/card.socket,fork" SYSTEM:true &
    card_relay=$!
    export PCSCLITE_CSOCK_NAME="$PWD/card.socket"
    deployment_status=0
    PATH="$PWD/programs:$PATH" ${cymenixos} deploy 127.0.0.1 ${target_generation} \
      --port ${forwarded_port} --image ${memory_image}/memory.tar --closure ${closure} \
      --overwrite ${target_serial} --passphrase-file ${passphrase_file} \
      --secret "$PWD/deployment_secret:${secret_target}" \
      --image-secret "$PWD/image_host_key:/etc/ssh/ssh_host_ed25519_key" ||
      deployment_status=$?
    kill "$card_relay"
    if [ "$deployment_status" -ne 0 ]; then
      exit "$deployment_status"
    fi
    image_key=$(${dropbear}/bin/dropbearkey -y -f image_host_key | grep ^ssh-ed25519)
    image_key=$(printf '%s' "$image_key" | cut -d " " -f 2)
    image_hosts="''${TMPDIR:-/tmp}/cymenixos/deployment/127.0.0.1-${forwarded_port}"
    if ! grep -q "$image_key" "$image_hosts"; then
      echo "error: kexec_deployment: the system in memory showed another host key" >&2
      exit 1
    fi
  '';
  unlock_command = ''
    endpoint_host_key=$(cat ${secrets}/endpoint_key.pub)
    printf '[127.0.0.1]:${forwarded_port} %s\n' "$endpoint_host_key" > endpoint_hosts
    printf '%s\n' ${lib.escapeShellArg passphrase} | ${openssh}/bin/ssh -i "$PWD/access_key" \
      -p ${forwarded_port} -o StrictHostKeyChecking=yes -o UserKnownHostsFile=endpoint_hosts \
      -o ConnectTimeout=5 -o ConnectionAttempts=20 root@127.0.0.1 /bin/unlock
  '';
  secret_command = ''
    attempt=0
    until ${openssh}/bin/ssh -i "$PWD/access_key" -p ${forwarded_port} \
      -o StrictHostKeyChecking=no -o UserKnownHostsFile=installed_hosts -o ConnectTimeout=5 \
      root@127.0.0.1 ${lib.escapeShellArg secret_probe}; do
      attempt=$((attempt + 1))
      if [ "$attempt" -ge 30 ]; then
        exit 1
      fi
      sleep 2
    done
  '';
  network_arguments = lib.concatStringsSep " " [
    "-netdev user,id=network,hostfwd=tcp:127.0.0.1:${forwarded_port}-:22"
    "-device e1000,netdev=network"
  ];
in
emulation.gate {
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
        {
          prompt = "cymenixos login:";
          command = secret_command;
        }
      ];
      success_report = "probe: secret present";
    }
  ];
}
