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
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ authority.machine_marker ];
  settings = structure "resolution" {
    nameservers = structure.list_field type.text;
  };
  interface = structure "resolution interface" {
    record_program = structure.field type.text { };
  };
}
