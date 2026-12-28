{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    port
    ;
in
port {
  adapters = cardinality.list;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.machine_marker ];
  interface = cymenixos.secrets.structures.publication;
}
