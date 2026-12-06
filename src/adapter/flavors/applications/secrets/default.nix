{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    port
    structure
    type
    ;
  inherit (structure) field list_field;
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  settings = structure "secrets" {
    names = list_field type.text;
  };
  interface = structure "secrets interface" {
    directory = field type.text { };
  };
}
