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
  adapters = cardinality.multiple "launcher";
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies.keyboard = type.option (type.adapter ports.flavors.input.keyboard);
  inherit (cymenixos.linux.structures.applications) interface;
}
