{ core, platform, ... }:
let
  inherit (core.module_system)
    cost
    port
    presence
    structure
    type
    ;
  inherit (structure) field;
in
port {
  adapter_cost = cost.migration;
  presence = presence.requirement;
  markers = [ core.authority.machine_marker ];
  settings = structure "users" {
    accounts = field (type.map platform.structures.login.login) { default = { }; };
  };
}
