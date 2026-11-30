{ core, platform, ... }:
let
  inherit (core.module_system) cost port;
in
port {
  adapter_cost = cost.activation;
  entry = "client";
  markers = [ core.authority.account_marker ];
  interface = platform.structures.applications.application;
}
