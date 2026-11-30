{ core, ports, ... }:
let
  inherit (core.module_system)
    cost
    port
    type
    ;
  inherit (ports.flavors.applications.files) directories;
in
port {
  adapter_cost = cost.activation;
  markers = [ core.authority.account_marker ];
  dependencies = {
    directories = type.adapter directories;
  };
}
