{ cymenixos, ... }:
let
  inherit (cymenixos) adapter ports;
  inherit (cymenixos.storage.firmware_partitions) bios_boot efi_system;
in
adapter {
  port = ports.system.storage.pools.firmware;
  name = "hybrid";
  implementation = _: {
    interface.partitions = [
      bios_boot
      efi_system
    ];
  };
}
