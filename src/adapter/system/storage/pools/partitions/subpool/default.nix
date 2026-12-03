{ cymenixos, ... }:
let
  inherit (cymenixos)
    cost
    port
    ports
    structure
    type
    ;
  inherit (ports.system.storage) pools unlocking;
  inherit (cymenixos.storage.structures) block_device;
  writer = structure "subpool writer" {
    program = structure.field type.text { };
    overhead = structure.field type.integer { };
  };
in
port {
  adapter_cost = cost.installation;
  markers = [ cymenixos.authority.machine_marker ];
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
    writer = structure.field (type.option writer) { default = null; };
  };
}
