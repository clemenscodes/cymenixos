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
  label = structure "label" {
    name = field type.text { };
    agent = field type.text { };
    program = field type.text { };
  };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  reception.structure = structure "multiplexer work" {
    labels = list_field label;
  };
}
