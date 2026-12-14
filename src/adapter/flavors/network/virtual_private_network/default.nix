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
  local_network = structure "virtual private network local network" {
    access = structure.field type.boolean { default = false; };
  };
  connection = structure "virtual private network connection" {
    automation = structure.field type.boolean { default = false; };
  };
  name_resolution = type.option (
    type.adapter ports.flavors.network.names.resolution
  );
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ authority.machine_marker ];
  dependencies = { inherit name_resolution; };
  settings = structure "virtual private network" {
    local_network = structure.field local_network { default = { }; };
    connection = structure.field connection { default = { }; };
  };
}
