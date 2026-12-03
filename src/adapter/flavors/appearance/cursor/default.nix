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
in
port {
  adapter_cost = cost.activation;
  markers = [ authority.account_marker ];
  settings = structure "cursor" {
    size = field type.integer { default = 16; };
  };
  interface = structure "cursor interface" {
    name = field type.text { };
    size = field type.integer { };
  };
}
