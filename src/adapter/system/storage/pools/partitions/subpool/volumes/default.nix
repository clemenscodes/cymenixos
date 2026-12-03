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
  adapter_cost = cost.installation;
  entry = "volume";
  presence = presence.requirement;
  markers = [ cymenixos.authority.machine_marker ];
  settings = structure "volume" {
    size = field (type.option type.text) {
      default = null;
      cost = cost.installation;
    };
  };
}
