{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    port
    structure
    type
    ;
in
port {
  adapters = cardinality.multiple "method";
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.machine_marker ];
  settings = structure "method" {
    services = structure.list_field type.text;
    position = structure.field type.integer { default = 0; };
  };
}
