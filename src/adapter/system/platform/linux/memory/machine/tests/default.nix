{ platform, cymenixos, ... }:
let
  memory_machine = import ../machine_configuration {
    inherit (platform) configuration;
    status.invocation = host_key: terminals: {
      program = "/nix/store/a-memory-status/bin/memory-status";
      arguments = [ host_key ] ++ terminals;
    };
  };
  configuration = memory_machine {
    processor.adapter = "intel";
    authorized_keys = [ "ssh-ed25519 AAAA owner" ];
    terminals = [ "tty1" ];
    extension.virtualization.hardware.adapter = [ "qemu" ];
  };
  console = configuration.flavors.console;
  assembled_memory_machine = import ../machine_configuration {
    inherit (platform) configuration;
    status.invocation =
      host_key: terminals:
      cymenixos.process.invocation "/memory-status/bin/memory-status" (
        [ host_key ] ++ terminals
      );
  };
  assembled = platform.machine (assembled_memory_machine {
    processor.adapter = "intel";
    authorized_keys = [ "ssh-ed25519 AAAA owner" ];
    terminals = [ "tty1" ];
  });
  token_realizations = assembled.outcome.realizations;
  smart_card_services =
    token_realizations."flavors.console.security.tokens.smart_card".services;
  hardware_token_roots =
    token_realizations."flavors.console.security.tokens.hardware_token.adapters.yubikey".root;
  service_names = map (service: service.name) (
    builtins.concatMap (value: value.services) smart_card_services
  );
  card_key = "preferences.owner.flavors.console.applications.keys.card.adapters.p11_kit";
  card_services = token_realizations.${card_key}.services;
  agent_key = "preferences.owner.flavors.console.applications.keys.agent.adapters.gnupg";
  agent_variable_names = map (variable: variable.name) (
    builtins.concatMap (
      value: (value.command or { }).variables or [ ]
    ) token_realizations.${agent_key}.root
  );
  card_service_names = map (service: service.name) (
    builtins.concatMap (value: value.services) card_services
  );
  variable_names = map (variable: variable.name) (
    builtins.concatMap (
      value: (value.command or { }).variables or [ ]
    ) hardware_token_roots
  );
  wired = {
    hardware_address = "2c:f0:5d:cd:37:1e";
    wake = [ "magic_packet" ];
  };
  named_console =
    (memory_machine {
      processor.adapter = "intel";
      authorized_keys = [ ];
      terminals = [ "tty1" ];
      host_name = "oro";
      discovery_domain = "lan";
    }).flavors.console;
  discovery_services = map (service: service.name) (
    builtins.concatMap (
      value: value.services
    ) token_realizations."flavors.console.network.names.discovery".services
  );
  waking_configuration = memory_machine {
    processor.adapter = "intel";
    authorized_keys = [ ];
    terminals = [ "tty1" ];
    network_interfaces = { inherit wired; };
  };
in
[
  {
    name =
      "the system in memory retains the interfaces of the machine with their wake, and none"
      + " where the machine states none";
    outcome = {
      waking = waking_configuration.system.hardware.network_interfaces;
      plain = configuration.system.hardware.network_interfaces;
    };
    expectation = {
      waking = { inherit wired; };
      plain = { };
    };
  }
  {
    name =
      "the system in memory announces the host name of the machine in its domain of discovery"
      + " through avahi, and its own name where the machine states none";
    outcome = {
      named = {
        host_name = named_console.identity.host_name.name;
        domain = named_console.network.names.discovery.domains.name;
      };
      plain = {
        host_name = console.identity.host_name.name;
        domain = console.network.names.discovery.domains.name;
      };
      discovery = {
        inherit (console.network.names.discovery) adapter publications;
      };
      cache = console.base.name_service.cache.adapter;
    };
    expectation = {
      named = {
        host_name = "oro";
        domain = "lan";
      };
      plain = {
        host_name = "cymenixos-memory";
        domain = "local";
      };
      discovery = {
        adapter = "avahi";
        publications = [ "addresses" ];
      };
      cache = "nsncd";
    };
  }
  {
    name = "the assembled system in memory runs avahi without errors";
    outcome = {
      inherit (assembled) errors;
      services = discovery_services;
    };
    expectation = {
      errors = [ ];
      services = [ "avahi" ];
    };
  }
  {
    name =
      "the system in memory runs pcscd and the hardware token of a YubiKey, so an installation"
      + " reaches the card plugged into the machine";
    outcome = {
      smart_card = console.security.tokens.smart_card.adapter;
      hardware_token = console.security.tokens.hardware_token.adapter;
    };
    expectation = {
      smart_card = "pcscd";
      hardware_token = [ "yubikey" ];
    };
  }
  {
    name =
      "the assembled system in memory starts pcscd and the server of the card of the machine,"
      + " and hands its command the module of PKCS#11 of the card plugged in and the client of a"
      + " forwarded card";
    outcome = {
      inherit (assembled) errors;
      services = service_names ++ card_service_names;
      variables = variable_names ++ agent_variable_names;
    };
    expectation = {
      errors = [ ];
      services = [
        "pcscd"
        "card_server"
      ];
      variables = [
        "PKCS11_MODULE"
        "PKCS11_CLIENT_MODULE"
        "PINENTRY_PROGRAM"
      ];
    };
  }
  {
    name = "the memory machine admits root by its keys alone, shows its status, lives in memory";
    outcome = {
      keys = console.network.remote.shell.authorized_keys;
      status = console.services.programs.status.handoff.arguments;
      login = console.session.login or null;
      processor = configuration.system.hardware.processor.adapter;
      disks = configuration.system.storage.disks.adapter;
      virtualization = console.virtualization.hardware.adapter;
    };
    expectation = {
      keys.root = [ "ssh-ed25519 AAAA owner" ];
      status = [
        "/etc/ssh/ssh_host_ed25519_key"
        "tty1"
      ];
      login = null;
      processor = "intel";
      disks = "memory_image";
      virtualization = [ "qemu" ];
    };
  }
  {
    name =
      "the kernel of the system in memory leaves the graphics to the framebuffer of the firmware, "
      + "so it never probes a GPU a kexec handed over without its firmware";
    outcome = console.startup.kernel.parameters;
    expectation = [ "nomodeset" ];
  }

]
