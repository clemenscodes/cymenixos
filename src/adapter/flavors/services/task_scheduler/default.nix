{ cymenixos, ... }:
let
  inherit (cymenixos)
    authority
    cardinality
    cost
    port
    structure
    ;
  inherit (structure) list_field;
  inherit (cymenixos.services.structures) task;
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ authority.machine_marker ];
  settings = structure "task scheduler" {
    tasks = list_field task;
  };
}
