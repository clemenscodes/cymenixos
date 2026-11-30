{ core, ... }:
let
  inherit (core.module_system)
    cost
    port
    structure
    type
    ;
  inherit (core.network.structures) tunnel;
in
port {
  adapter_cost = cost.activation;
  entry = "tunnel";
  markers = [ core.authority.machine_marker ];
  settings = structure "tunnel" {
    interface_name = structure.field type.text { };
    addresses = structure.list_field type.text;
    routes = structure.list_field tunnel.route;
  };
}
