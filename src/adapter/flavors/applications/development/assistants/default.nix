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
  inherit (cymenixos.process.structures) invocation;
  label = structure "assistant label" {
    name = field type.text { };
    agent = field type.text { };
    program = field type.text { };
  };
in
port {
  adapters = cardinality.list;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  settings = structure "assistant" {
    instructions = field (type.option type.text) { default = null; };
  };
  interface = structure "assistant interface" {
    agent_server = field (type.option invocation) { default = null; };
    labels = list_field label;
  };
}
