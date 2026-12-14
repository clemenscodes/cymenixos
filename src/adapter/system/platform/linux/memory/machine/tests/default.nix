{ platform, ... }:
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
  wired = {
    hardware_address = "2c:f0:5d:cd:37:1e";
    wake = [ "magic_packet" ];
  };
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
      "the system in memory keeps the interfaces of the machine with their wake, and none"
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
