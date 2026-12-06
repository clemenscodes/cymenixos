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
    file_system
    partition_record
    partition_table
    ;
in
port {
  adapters = cardinality.multiple "pool";
  adapter_cost = cost.migration;
  markers = [ cymenixos.authority.machine_marker ];
  dependencies = {
    disks = type.collection ports.system.hardware.disks;
    partitions = type.collection ports.system.storage.pools.partitions;
    firmware = type.option (type.adapter ports.system.storage.pools.firmware);
  };
  settings = structure "pool" {
    disks = structure.field (type.list type.text) {
      default = [ ];
      cost = cost.installation;
    };
  };
  interface = structure "pool interface" {
    disks = structure.field (type.list type.text) { };
    table = structure.field partition_table { };
    partitions = structure.field (type.list partition_record) { };
    devices = structure.field (type.map block_device) { };
    file_systems = structure.field (type.map file_system.interface) {
      default = { };
    };
    identifier = structure.field (type.option type.text) { default = null; };
    tables = structure.field (type.map type.text) { default = { }; };
  };
}
