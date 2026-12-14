{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    port
    structure
    ;
  inherit (cymenixos.security.structures.authentication) purpose;
in
port {
  adapters = cardinality.multiple "method";
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.machine_marker ];
  settings = structure "method" {
    purposes = structure.list_field purpose;
  };
}
