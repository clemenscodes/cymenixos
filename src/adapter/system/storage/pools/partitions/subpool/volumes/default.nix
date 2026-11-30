{ core, ... }:
let
  inherit (core.module_system)
    cost
    port
    presence
    structure
    type
    ;
in
port {
  adapter_cost = cost.installation;
  entry = "volume";
  presence = presence.requirement;
  markers = [ core.authority.machine_marker ];
  settings = structure "volume" {
    size = structure.field (type.option type.text) {
      default = null;
      cost = cost.installation;
    };
  };
}
