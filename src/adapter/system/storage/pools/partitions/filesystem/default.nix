{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    port
    ports
    type
    ;
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.installation;
  markers = [ cymenixos.authority.machine_marker ];
  dependencies = {
    pool = type.adapter ports.system.storage.pools;
    partitions = type.collection ports.system.storage.pools.partitions;
    unlocking = type.option (type.adapter ports.system.storage.unlocking);
    storage = type.adapter ports.system.storage;
  };
  inherit (cymenixos.storage.structures.file_system) settings;
  inherit (cymenixos.storage.structures.file_system) interface;
}
