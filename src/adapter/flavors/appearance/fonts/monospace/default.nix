{ core, ... }:
let
  inherit (core.module_system) cost port;
  inherit (core.appearance) structures;
in
port {
  adapter_cost = cost.activation;
  markers = [ core.authority.account_marker ];
  settings = structures.font_settings;
  interface = structures.font;
}
