{ cymenixos, ... }:
let
  inherit (cymenixos)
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
  markers = [ cymenixos.authority.machine_marker ];
  settings = structure "time zone" { name = field type.text { }; };
}
