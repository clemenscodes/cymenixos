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
  inherit (ports.system.storage) pools unlocking;
  inherit (core.storage.structures) block_device;
in
port {
  adapter_cost = cost.installation;
  markers = [ core.authority.machine_marker ];
  dependencies = {
    pool = type.adapter pools;
    partitions = type.collection pools.partitions;
    unlocking = type.option (type.adapter unlocking);
    volumes = type.collection pools.partitions.subpool.volumes;
  };
  settings = structure "subpool" {
    name = structure.field type.text { cost = cost.installation; };
  };
  interface = structure "subpool interface" {
    devices = structure.field (type.map block_device) { };
  };
}
