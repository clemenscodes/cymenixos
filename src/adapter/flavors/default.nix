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
  adapter_cost = cost.reboot;
  entry = "flavor";
  presence = presence.requirement;
  markers = [ core.authority.machine_marker ];
  collection = structure "flavors" {
    default_flavor = structure.field type.entry { };
  };
}
