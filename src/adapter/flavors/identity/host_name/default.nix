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
  adapter_cost = cost.activation;
  presence = presence.requirement;
  markers = [ core.authority.machine_marker ];
  settings = structure "host name" {
    name = structure.field type.text { };
  };
}
