{ core, ... }:
let
  inherit (core.module_system)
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
  adapter_cost = cost.activation;
  markers = [ core.authority.account_marker ];
  reception.structure = structure "multiplexer work" {
    labels = list_field label;
  };
}
