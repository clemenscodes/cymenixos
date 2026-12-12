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
  connection = structure "virtual private network connection" {
    start = structure.field (type.enumeration [
      "manual"
      "automatic"
    ]) { default = "manual"; };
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
    account_file = structure.field type.text { };
    local_network = structure.field network_access { default = "isolation"; };
    connection = structure.field connection { default = { }; };
  };
}
