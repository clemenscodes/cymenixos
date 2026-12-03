{ cymenixos, ... }:
let
  inherit (cymenixos)
    authority
    cost
    port
    structure
    type
    ;
  inherit (structure) field;
  inherit (cymenixos.appearance) mode structures;
in
port {
  adapter_cost = cost.activation;
  markers = [ authority.account_marker ];
  interface = structure "theme interface" {
    name = field type.text { };
    mode = field mode { };
    palette = field structures.palette { };
  };
}
