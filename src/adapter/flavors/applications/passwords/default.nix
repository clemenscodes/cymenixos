{ core, ... }:
let
  inherit (core.module_system) cost port;
in
port {
  adapter_cost = cost.activation;
  markers = [ core.authority.account_marker ];
}
