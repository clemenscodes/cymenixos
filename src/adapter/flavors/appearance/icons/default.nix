{ cymenixos, ... }:
let
  inherit (cymenixos)
    authority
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
  markers = [ authority.account_marker ];
  dependencies.theme = type.option (type.adapter ports.flavors.appearance.theme);
  settings = structure "icons" {
    appearance = field cymenixos.appearance.structures.exception {
      default = { };
    };
  };
  interface = structure "icons interface" {
    name = field type.text { };
    package = field type.derivation { };
  };
}
