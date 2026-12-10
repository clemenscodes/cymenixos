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
    subpool = type.adapter ports.system.storage.pools.partitions.subpool;
    volumes = type.collection ports.system.storage.pools.partitions.subpool.volumes;
    unlocking = type.option (type.adapter ports.system.storage.unlocking);
    storage = type.adapter ports.system.storage;
  };
  inherit (cymenixos.storage.structures.file_system) settings;
  inherit (cymenixos.storage.structures.file_system) interface;
}
