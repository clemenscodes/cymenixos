{ cymenixos, ... }:
let
  inherit (cymenixos)
    authority
    cardinality
    cost
    port
    structure
    type
    ;
  inherit (cymenixos.network.structures) tunnel;
in
port {
  adapters = cardinality.multiple "tunnel";
  adapter_cost = cost.activation;
  markers = [ authority.machine_marker ];
  settings = structure "tunnel" {
    interface_name = structure.field type.text { };
    addresses = structure.list_field type.text;
    routes = structure.list_field tunnel.route;
  };
}
