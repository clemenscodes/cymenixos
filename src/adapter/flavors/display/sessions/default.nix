{ core, ... }:
let
  inherit (core.module_system) cost port presence;
in
port {
  entry = "session";
  adapter_cost = cost.activation;
  presence = presence.option;
  markers = [ core.authority.machine_marker ];
}
