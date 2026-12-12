{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    port
    structure
    type
    ;
  inherit (structure) field list_field;
  backend = structure "portal backend" {
    package = field type.derivation { };
    name = field type.text { };
    desktop = field (type.option type.text) { default = null; };
    interfaces = list_field type.text;
  };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.machine_marker ];
  reception.structure = structure "portals reception" {
    backends = list_field backend;
  };
}
