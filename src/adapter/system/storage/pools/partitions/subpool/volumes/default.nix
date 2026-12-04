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
  growth = structure "volume growth" {
    reserve = field type.text { };
    step = field type.text { };
    limit = field type.text { };
  };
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
    growth = field (type.option growth) {
      default = null;
      cost = cost.activation;
    };
  };
}
