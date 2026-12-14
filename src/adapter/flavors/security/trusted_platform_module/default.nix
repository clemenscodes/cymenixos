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
  sealing = structure "trusted platform module sealing" {
    program = field type.text { };
    verification = field type.text { };
  };
  unsealing = structure "trusted platform module unsealing" {
    program = field type.text { };
    contents = list_field type.text;
    modules = list_field type.text;
  };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.machine_marker ];
  interface = structure "trusted platform module interface" {
    sealing = field sealing { };
    unsealing = field unsealing { };
  };
}
