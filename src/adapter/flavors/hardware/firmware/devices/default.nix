{ core, ... }:
let
  inherit (core.module_system) cost port presence;
in
port {
  adapter_cost = cost.reboot;
  presence = presence.option;
  markers = [ core.authority.machine_marker ];
}
