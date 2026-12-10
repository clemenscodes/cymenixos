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
  inherit (cymenixos.storage.structures) root;
  inherit (ports.system.storage) pools;
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.installation;
  markers = [ cymenixos.authority.machine_marker ];
  dependencies = {
    pools = type.map (type.adapter pools);
    subpools = type.map (type.adapter pools.partitions.subpool);
    unlocking = type.option (type.adapter ports.system.storage.unlocking);
  };
  settings = structure "storage" {
    root = structure.field root { cost = cost.installation; };
  };
  interface = structure "storage interface" {
    root = structure.field root { };
  };
}
