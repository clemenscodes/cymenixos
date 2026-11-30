{
  core,
  ports,
  ...
}:
let
  inherit (core.module_system)
    cost
    port
    structure
    type
    ;
  inherit (core.storage.structures) block_device;
in
port {
  adapter_cost = cost.migration;
  entry = "pool";
  markers = [ core.authority.machine_marker ];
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
      structure.field (type.list core.storage.structures.partition_record)
        { };
    devices = structure.field (type.map block_device) { };
  };
}
