{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    port
    structure
    type
    ;
  inherit (structure) field;
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.machine_marker ];
  settings = structure "locale" { language_tag = field type.text { }; };
  interface = structure "locale interface" {
    language_tag = field type.text { };
    archive = field type.text { };
  };
}
