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
  entry = "disk";
  presence = presence.requirement;
  markers = [ cymenixos.authority.machine_marker ];
  settings = structure "disk" {
    serial = field type.text { cost = cost.installation; };
    namespace = field (type.option type.integer) {
      default = null;
      cost = cost.installation;
    };
  };
}
