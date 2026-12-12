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
  inclusions = type.enumeration [
    "inclusion"
    "exclusion"
  ];
  case_matchings = type.enumeration [
    "distinction"
    "indifference"
    "capital_distinction"
  ];
  overflows = type.enumeration [
    "preview"
    "omission"
  ];
  paths = structure "search paths" {
    hidden_files = field inclusions { default = "inclusion"; };
    exclusions = field (type.list type.text) { default = [ ".git/*" ]; };
  };
  lines = structure "search lines" {
    width = field (type.option type.integer) { default = 150; };
    overflow = field overflows { default = "preview"; };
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
}
