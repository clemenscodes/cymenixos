{ cymenixos, ... }:
let
  inherit (cymenixos)
    cost
    port
    presence
    structure
    type
    ;
in
port {
  adapter_cost = cost.activation;
  presence = presence.requirement;
  markers = [ cymenixos.authority.machine_marker ];
  settings = structure "host name" {
    name = structure.field type.text { };
  };
}
