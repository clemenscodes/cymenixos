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
  network_access = type.enumeration [
    "isolation"
    "access"
  ];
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
    account_file = structure.field type.text { };
    local_network = structure.field network_access { default = "isolation"; };
  };
}
