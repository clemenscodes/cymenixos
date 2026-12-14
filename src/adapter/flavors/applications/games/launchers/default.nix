{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    port
    ;
in
port {
  adapters = cardinality.multiple "launcher";
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  inherit (cymenixos.applications.structures) interface;
}
