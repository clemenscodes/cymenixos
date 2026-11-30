{ core, ports, ... }:
let
  inherit (core.module_system)
    cost
    port
    type
    ;
in
port {
  adapter_cost = cost.activation;
  markers = [ core.authority.account_marker ];
  dependencies = {
    server = type.adapter ports.flavors.applications.media.music.server;
  };
}
