{ cymenixos, ... }:
let
  inherit (cymenixos)
    cost
    port
    ports
    structure
    type
    ;
  inherit (cymenixos.storage.structures) block_device;
in
port {
  adapter_cost = cost.migration;
  entry = "pool";
  markers = [ cymenixos.authority.machine_marker ];
  dependencies = {
    disks = type.collection ports.system.hardware.disks;
    partitions = type.collection ports.system.storage.pools.partitions;
  };
  settings = structure "pool" {
    disks = structure.field (type.list type.text) {
      default = [ ];
      cost = cost.installation;
    };
  };
  interface = structure "pool interface" {
    disks = structure.field (type.list type.text) { };
    partitions =
      structure.field (type.list cymenixos.storage.structures.partition_record)
        { };
    devices = structure.field (type.map block_device) { };
    identifier = structure.field (type.option type.text) { default = null; };
  };
}
