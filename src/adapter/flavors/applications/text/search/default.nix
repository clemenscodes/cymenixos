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
  inherit (structure) field;
  case_matchings = type.enumeration [
    "distinction"
    "indifference"
    "capital_distinction"
  ];
  paths = structure "search paths" {
    hidden_files = field type.boolean { default = true; };
    exclusions = field (type.list type.text) { default = [ ]; };
  };
  lines = structure "search lines" {
    width = field (type.option type.integer) { default = null; };
    preview = field (type.option type.boolean) { default = null; };
  };
in
port {
  adapters = cardinality.list;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies.theme = type.option (type.adapter ports.flavors.appearance.theme);
  settings = structure "search" {
    paths = field paths { default = { }; };
    case = field case_matchings { default = "capital_distinction"; };
    lines = field lines { default = { }; };
    appearance = field cymenixos.appearance.structures.exception { default = { }; };
  };
  interface = structure "search interface" {
    program = field type.text { };
    line_listing = field type.text { };
  };
}
