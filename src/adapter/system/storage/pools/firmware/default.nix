{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    port
    structure
    type
    ;
  inherit (cymenixos.storage.structures) firmware_partition;
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.installation;
  markers = [ cymenixos.authority.machine_marker ];
  interface = structure "pool firmware interface" {
    partitions = structure.field (type.list firmware_partition) { };
  };
}
