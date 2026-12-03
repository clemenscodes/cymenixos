{ cymenixos, ... }:
let
  inherit (cymenixos)
    cost
    port
    ports
    type
    ;
in
port {
  adapter_cost = cost.installation;
  markers = [ cymenixos.authority.machine_marker ];
  dependencies = {
    subpool = type.adapter ports.system.storage.pools.partitions.subpool;
    storage = type.adapter ports.system.storage;
  };
  inherit (cymenixos.storage.structures.file_system) settings;
  inherit (cymenixos.storage.structures.file_system) interface;
}
