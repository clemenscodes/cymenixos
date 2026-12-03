{ cymenixos, ... }:
let
  inherit (cymenixos)
    authority
    cost
    port
    presence
    structure
    type
    ;
  inherit (structure) field;
in
port {
  adapter_cost = cost.activation;
  presence = presence.option;
  markers = [ authority.machine_marker ];
  settings = structure "banner" { text = field type.text { }; };
}
