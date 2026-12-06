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
  repetition = structure "keyboard repetition" {
    delay = field type.integer { };
    rate = field type.integer { };
  };
  repetition_field = field (type.option repetition) { default = null; };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  settings = structure "keyboard" {
    layout = field type.text { };
    variant = field (type.option type.text) { default = null; };
    options = list_field type.text;
    repetition = repetition_field;
  };
  interface = structure "keyboard interface" {
    layout = field type.text { };
    variant = field (type.option type.text) { };
    options = field (type.list type.text) { };
    repetition = field (type.option repetition) { };
  };
}
