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
  interface = structure "icons interface" {
    name = field type.text { };
  };
}
