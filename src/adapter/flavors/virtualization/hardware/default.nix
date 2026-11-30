{ core, ... }:
let
  inherit (core.module_system) cost port;
in
port {
  adapter_cost = cost.reboot;
  markers = [ core.authority.machine_marker ];
}
