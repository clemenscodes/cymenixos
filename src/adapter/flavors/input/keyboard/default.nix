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
  inherit (cymenixos.input.structures) bindings;
  repetition = structure "keyboard repetition" {
    delay = field type.integer { };
    rate = field type.integer { };
  };
  repetition_field = field (type.option repetition) { default = null; };
  registry = structure "keyboard registry" {
    directory = field type.text { };
  };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  settings = structure "keyboard" {
    model = field (type.option type.text) { default = null; };
    layout = field type.text { };
    variant = field (type.option type.text) { default = null; };
    options = list_field type.text;
    repetition = repetition_field;
    bindings = field bindings { default = { }; };
  };
  interface = structure "keyboard interface" {
    model = field (type.option type.text) { };
    layout = field type.text { };
    variant = field (type.option type.text) { };
    options = field (type.list type.text) { };
    repetition = field (type.option repetition) { };
    bindings = field bindings { };
    registry = field registry { };
  };
}
