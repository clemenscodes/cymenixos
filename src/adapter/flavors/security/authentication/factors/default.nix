{ core, ... }:
let
  inherit (core.module_system) cost port;
in
port {
  adapter_cost = cost.activation;
  entry = "factor";
  markers = [ core.authority.machine_marker ];
}
