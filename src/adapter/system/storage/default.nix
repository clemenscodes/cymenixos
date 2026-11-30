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
  inherit (core.storage.structures) root;
  inherit (ports.system.storage) pools;
in
port {
  adapter_cost = cost.installation;
  markers = [ core.authority.machine_marker ];
  dependencies = {
    pools = type.map (type.adapter pools);
    subpools = type.map (type.adapter pools.partitions.subpool);
  };
  settings = structure "storage" {
    root = structure.field root { cost = cost.installation; };
  };
  interface = structure "storage interface" {
    root = structure.field root { };
  };
}
