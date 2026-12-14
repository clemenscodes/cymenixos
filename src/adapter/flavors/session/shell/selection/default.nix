{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    port
    ports
    structure
    type
    ;
  inherit (structure) field option_field;
  pickers = structure "selection pickers" {
    files = field type.text { };
    lines = option_field type.text;
  };
in
port {
  adapters = cardinality.list;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies.theme = type.option (type.adapter ports.flavors.appearance.theme);
  settings = structure "selection" {
    default_selector = field (type.option type.selection) { default = null; };
    appearance = field cymenixos.appearance.structures.exception {
      default = { };
    };
  };
  interface = structure "selection interface" {
    pickers = field pickers { };
    program = field type.text { };
    default_selector = field type.boolean { default = false; };
  };
}
