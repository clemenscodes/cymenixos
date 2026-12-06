_:
let
  configuration = import ../. {
    processor = "intel";
    authorized_keys = [ "ssh-ed25519 AAAA owner" ];
    terminals = [ "tty1" ];
    extension.virtualization.hardware.adapter = "qemu";
  };
  console = configuration.flavors.console;
in
[
  {
    name = "the memory machine admits root with the stated keys alone and lives in memory";
    outcome = {
      keys = console.network.remote.shell.authorized_keys;
      inherit (console.session.login) terminals;
      processor = configuration.system.hardware.processor.adapter;
      disks = configuration.system.storage.disks.adapter;
      virtualization = console.virtualization.hardware.adapter;
    };
    expectation = {
      keys.root = [ "ssh-ed25519 AAAA owner" ];
      terminals = [ "tty1" ];
      processor = "intel";
      disks = "memory_image";
      virtualization = "qemu";
    };
  }
]
