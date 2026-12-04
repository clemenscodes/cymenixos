{ cymenixos, ... }:
let
  inherit (cymenixos) adapter ports;
  inherit (cymenixos.storage.firmware_partitions) bios_boot;
in
adapter {
  port = ports.system.storage.pools.firmware;
  name = "bios";
  implementation = _: {
    interface.partitions = [ bios_boot ];
  };
}
