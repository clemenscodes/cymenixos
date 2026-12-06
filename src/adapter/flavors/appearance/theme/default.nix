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
  inherit (cymenixos.appearance) mode structures;
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ authority.account_marker ];
  interface = structure "theme interface" {
    name = field type.text { };
    mode = field mode { };
    palette = field structures.palette { };
  };
}
