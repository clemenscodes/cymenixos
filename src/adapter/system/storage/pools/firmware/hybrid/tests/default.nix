{ cymenixos, ... }:
let
  ports.system.storage.pools.firmware = {
    key = "system.storage.pools.(pool).firmware";
    dependencies = { };
  };
  firmware = import ../. {
    cymenixos = cymenixos // {
      inherit ports;
    };
  };
  inherit ((firmware.implementation { }).interface) partitions;
in
[
  {
    name = "the adapter hybrid of a pool states the partitions of its firmware";
    outcome = {
      port = firmware.port.key;
      inherit (firmware) name;
      names = map (partition: partition.name) partitions;
      kinds = map (partition: partition.kind) partitions;
    };
    expectation = {
      port = "system.storage.pools.(pool).firmware";
      name = "hybrid";
      names = [
        "bios_boot"
        "efi_system"
      ];
      kinds = [
        "bios_boot"
        "efi_system"
      ];
    };
  }
]
