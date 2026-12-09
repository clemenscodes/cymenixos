{
  closureInfo,
  core,
  coreutils,
  cryptsetup,
  lib,
  libfido2,
  emulation,
  nix,
  openssh,
  platform,
  util-linux,
  writeShellApplication,
}:
let
  inherit (core) authentication process;
  inherit (emulation) report_program rest_invocation;
  target_serial = "cymenixos-target";
  passphrase = "test-passphrase";
  second_key = "second-card-key";
  salt = "AAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGxwdHh8=";
  forwarded_port = "2222";
  access_key = builtins.readFile ./foreign_code/access_key.pub;
  target_system = {
    users.adapter = "account_database";
    hardware = {
      disks.target.serial = target_serial;
      firmware.platform.adapter = "uefi";
      processor.adapter = "amd";
      model.adapter = "wired_board";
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
            size = "64M";
            encryption = "ciphertext";
            filesystem = {
              adapter = "ext4";
              mount_point = "/vault";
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
        factors = {
          phrase.adapter = "passphrase";
          token = {
            adapter = "fido2";
            adapters.fido2.salt = salt;
          };
        };
        policy = authentication.conjunction [
          (authentication.factor "phrase")
          (authentication.factor "token")
        ];
        endpoint = {
          adapter = "dropbear";
          authorized_keys = [ access_key ];
        };
      };
      disks.adapter = "device";
    };
  };
  board_platform = platform.extension [ ./src/adapter ];
  target = board_platform.machine {
    system = target_system;
    flavors = {
      default_flavor = "console";
      console = lib.recursiveUpdate emulation.console_flavor {
        base.userland.adapter = "busybox";
      };
    };
  };
  cymenixos = "${platform.packages.cymenixos}/bin/cymenixos";
  closure = closureInfo { rootPaths = [ target.generation ]; };
  enrollment_probe = writeShellApplication {
    name = "enrollment-probe";
    runtimeInputs = [
      coreutils
      cryptsetup
      libfido2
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
      attempt=0
      until [ -n "$(fido2-token -L)" ]; do
        attempt=$((attempt + 1))
        if [ "$attempt" -ge 20 ]; then
          error_report "no card"
        fi
        sleep 0.5
      done
      printf '%s\n%s\n' ${lib.escapeShellArg passphrase} ${lib.escapeShellArg passphrase} \
        | ${cymenixos} enroll --salt ${salt} --output /run/derived \
        || error_report "enroll status $?"
      report "derived $(cat /run/derived)"
      ${cymenixos} install ${target.generation} --closure ${closure} \
        --passphrase-file /run/derived || error_report "install status $?"
      vault=$(blkid --list-one --output device --match-token PARTLABEL=vault)
      derived=$(cat /run/derived)
      DM_DISABLE_UDEV=1 cryptsetup open --key-file <(printf '%s' "$derived") \
        "$vault" admission-vault || error_report "vault opening status $?"
      ln -sfn ${target.generation} /run/cymenixos/generation
      printf '%s\n%s\n' "$derived" ${second_key} | ${cymenixos} accept \
        || error_report "accept status $?"
      cryptsetup open --test-passphrase --key-file <(printf '%s' ${second_key}) "$vault" \
        || error_report "the key of the second card opens nothing"
      DM_DISABLE_UDEV=1 cryptsetup close admission-vault
      report "installed"
    '';
  };
  enrollment_invocation =
    process.invocation "${enrollment_probe}/bin/enrollment-probe"
      [ ];
  enrollment_step = process.step "enrollment" enrollment_invocation { };
  installer_flavor = removeAttrs emulation.console_flavor [ "session" ] // {
    services.programs.enrollment = {
      adapter = "plan";
      output = "console";
      steps = [ enrollment_step ];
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
  session = remote_command: ''
    ${openssh}/bin/ssh -i "$PWD/access_key" -p ${forwarded_port} -o StrictHostKeyChecking=no \
      -o UserKnownHostsFile=endpoint_hosts -o ConnectTimeout=5 -o ConnectionAttempts=20 \
      root@127.0.0.1 ${remote_command}
  '';
  remote_command = ''
    install --mode 0600 ${./foreign_code/access_key} access_key
    derived_line=$(grep --text --only-matching 'probe: derived [0-9a-f]*' serial-1.log)
    derived_key=''${derived_line##* }
    attempt=0
    until challenge=$(${session "cat /run/cymenixos/unlocking.challenge"}); do
      attempt=$((attempt + 1))
      if [ "$attempt" -ge 30 ]; then
        exit 1
      fi
      sleep 2
    done
    if [ "$challenge" != "cymenixos ${salt}" ]; then
      echo "error: card_unlock: the challenge is $challenge" >&2
      exit 1
    fi
    printf 'key:%s\n' "$derived_key" | ${session "/bin/unlock"}
  '';
  remote_boot = {
    attachment = "blank_disks";
    boot_source = "uefi";
    boot_report = "Enter passphrase for";
    probe_bound_seconds = 120;
    host_inputs = [
      {
        prompt = "Enter passphrase for";
        command = remote_command;
      }
    ];
    success_report = "cymenixos login:";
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
  name = "card_unlock";
  machine = installer;
  report_tag = "card_unlock";
  emulator = emulation.card_emulator;
  display_arguments = lib.concatStringsSep " " [
    "-device qemu-xhci,id=card_bus"
    "-device canokey,bus=card_bus.0,file=card.state"
    "-netdev user,id=network,hostfwd=tcp:127.0.0.1:${forwarded_port}-:22"
    "-device e1000,netdev=network"
  ];
  blank_disks = [
    {
      role = "target";
      serial = target_serial;
      size = "2G";
    }
  ];
  boot_report = "probe: installer ready";
  success_report = "probe: installed";
  probe_bound_seconds = 300;
  subsequent_boots = [
    target_boot
    remote_boot
  ];
}
