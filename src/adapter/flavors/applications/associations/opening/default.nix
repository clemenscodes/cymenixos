{ cymenixos, ... }:
let
  inherit (cymenixos)
    authority
    cardinality
    cost
    port
    structure
    type
    ;
  inherit (structure) field;
  routes = type.enumeration [
    "application"
    "portal"
  ];
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ authority.account_marker ];
  settings = structure "opening" {
    route = field routes { default = "application"; };
  };
  interface = structure "opening interface" {
    program = field type.text { };
  };
}
