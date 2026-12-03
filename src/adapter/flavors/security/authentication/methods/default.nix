{ cymenixos, ... }:
let
  inherit (cymenixos)
    cost
    port
    structure
    type
    ;
in
port {
  adapter_cost = cost.activation;
  entry = "method";
  markers = [ cymenixos.authority.machine_marker ];
  settings = structure "method" {
    services = structure.list_field type.text;
    position = structure.field type.integer { default = 0; };
  };
}
