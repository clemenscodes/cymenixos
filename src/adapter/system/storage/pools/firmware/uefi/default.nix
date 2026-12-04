{ cymenixos, ... }:
let
  inherit (cymenixos) adapter ports;
  inherit (cymenixos.storage.firmware_partitions) efi_system;
in
adapter {
  port = ports.system.storage.pools.firmware;
  name = "uefi";
  implementation = _: {
    interface.partitions = [ efi_system ];
  };
}
