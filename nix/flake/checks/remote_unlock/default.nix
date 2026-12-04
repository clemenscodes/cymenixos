{
  closureInfo,
  core,
  coreutils,
  lib,
  machine_run,
  nix,
  platform,
  util-linux,
  writeShellApplication,
}:
let
  inherit (core) authentication process;
  inherit (machine_run) report_program rest_invocation;
  board_platform = platform.extension [ ./src/adapter ];
  target_serial = "cymenixos-target";
  passphrase = "test-passphrase";
  forwarded_port = "2222";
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
          authorized_keys = [ (builtins.readFile ./foreign_code/access_key.pub) ];
        };
      };
      disks.adapter = "device";
    };
  };
  target_flavor = lib.recursiveUpdate machine_run.console_flavor {
    base.userland.adapter = "busybox";
  };
  target = board_platform.machine {
    system = target_system;
    flavors = {
      default_flavor = "console";
      console = target_flavor;
    };
  };
  target_generation = builtins.seq (machine_run.machine_outcome target) target.generation;
  cymenixos = "${platform.transition_program}/bin/cymenixos";
  closure = closureInfo { rootPaths = [ target_generation ]; };
  installation_probe = writeShellApplication {
    name = "remote-unlock-installation";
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
  installation_invocation =
    process.invocation "${installation_probe}/bin/remote-unlock-installation"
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
  session = input: remote_command: ''
    install --mode 0600 ${./foreign_code/access_key} access_key
    ${input} ssh -i access_key -p ${forwarded_port} -o StrictHostKeyChecking=no \
      -o UserKnownHostsFile=known_hosts -o ConnectTimeout=5 -o ConnectionAttempts=20 \
      root@127.0.0.1 ${remote_command}
  '';
  unlock_input = phrase: {
    prompt = "Enter passphrase for";
    command = session "printf '%s\\n' ${lib.escapeShellArg phrase} |" "/bin/unlock";
  };
  network_arguments = lib.concatStringsSep " " [
    "-netdev user,id=network,hostfwd=tcp:127.0.0.1:${forwarded_port}-:22"
    "-device e1000,netdev=network"
  ];
in
machine_run.gate {
  name = "remote_unlock";
  machine = installer;
  report_tag = "remote_unlock";
  memory = "2048";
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
      probe_bound_seconds = 120;
      host_inputs = [ (unlock_input passphrase) ];
      success_report = "cymenixos login:";
    }
    {
      attachment = "blank_disks";
      boot_source = "uefi";
      boot_report = "Enter passphrase for";
      probe_bound_seconds = 180;
      host_inputs = [
        (unlock_input "wrong")
        (unlock_input "wrong")
        (unlock_input "wrong")
        {
          prompt = "step unlocking";
          command = session "" "'echo probe: rescue over ssh > /dev/console'";
        }
      ];
      error_exemptions = [ "step unlocking" ];
      success_report = "probe: rescue over ssh";
    }
  ];
}
