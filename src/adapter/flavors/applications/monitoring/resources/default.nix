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
  inherit (structure) field;
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies.theme = type.option (type.adapter ports.flavors.appearance.theme);
  settings = structure "resources" {
    appearance = field cymenixos.appearance.structures.exception { default = { }; };
  };
}
