{ cymenixos, ... }:
let
  inherit (cymenixos)
    authority
    cardinality
    cost
    port
    ports
    structure
    type
    ;
  inherit (cymenixos.network.structures) tunnel;
  transmission_unit = structure "tunnel transmission unit" {
    maximum = structure.field (type.option type.integer) { default = null; };
  };
  name_resolution = type.option (
    type.adapter ports.flavors.network.names.resolution
  );
in
port {
  adapters = cardinality.multiple "tunnel";
  adapter_cost = cost.activation;
  markers = [ authority.machine_marker ];
  dependencies = { inherit name_resolution; };
  settings = structure "tunnel" {
    interface_name = structure.field type.text { };
    addresses = structure.list_field type.text;
    routes = structure.list_field tunnel.route;
    transmission_unit = structure.field transmission_unit { default = { }; };
    name_servers = structure.list_field type.text;
  };
}
