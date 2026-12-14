{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    port
    ports
    structure
    type
    ;
  inherit (cymenixos.storage.structures)
    block_device
    partition_record
    ;
in
port {
  adapters = cardinality.multiple "pool";
  adapter_cost = cost.migration;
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
    partitions = structure.field (type.list partition_record) { };
    devices = structure.field (type.map block_device) { };
    identifier = structure.field (type.option type.text) { default = null; };
    tables = structure.field (type.map type.text) { default = { }; };
    medium = structure.field (type.enumeration [
      "fixed_disk"
      "optical_disc"
      "memory_archive"
    ]) { default = "fixed_disk"; };
  };
}
