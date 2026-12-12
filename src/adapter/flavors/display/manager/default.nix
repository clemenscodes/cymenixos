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
  inherit (ports.flavors) appearance display;
  repetitions = type.enumeration [
    "single_login"
    "repeated_login"
  ];
  automatic_login = structure "automatic login" {
    account = field type.text { };
    session = field type.text { };
    repetition = field repetitions { default = "single_login"; };
  };
  presences = type.enumeration [
    "presence"
    "absence"
  ];
  presence_field = field (type.option presences) { default = null; };
  memory = structure "manager memory" {
    account = presence_field;
    session = presence_field;
  };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.machine_marker ];
  dependencies = {
    sessions = type.map (type.adapter display.sessions);
    theme = type.map (type.adapter appearance.theme);
    cursor = type.map (type.adapter appearance.cursor);
    fonts.text = type.map (type.adapter appearance.fonts.text);
    region = type.map (type.adapter ports.flavors.region);
  };
  settings = structure "manager" {
    automatic_login = field (type.option automatic_login) { default = null; };
    memory = field memory { default = { }; };
    appearance = field cymenixos.appearance.structures.exception { default = { }; };
    region = field cymenixos.region.structures.exception { default = { }; };
    input = field cymenixos.input.structures.exception { default = { }; };
  };
}
