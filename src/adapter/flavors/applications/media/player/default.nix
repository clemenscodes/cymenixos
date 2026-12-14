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
  inherit (cymenixos.appearance.structures) exception;
  inherit (ports.flavors) appearance region;
  track_playbacks = type.enumeration [
    "selection"
    "mixture"
  ];
  audio = structure "player audio" {
    tracks = field track_playbacks { default = "selection"; };
  };
  language_sources = type.enumeration [ "region" ];
in
port {
  adapters = cardinality.list;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies = {
    theme = type.option (type.adapter appearance.theme);
    fonts.text = type.option (type.adapter appearance.fonts.text);
    region = type.option (type.adapter region);
  };
  settings = structure "player" {
    default_player = field (type.option type.selection) { default = null; };
    appearance = field exception { default = { }; };
    audio = field audio { default = { }; };
    languages = field (type.option language_sources) { default = "region"; };
  };
  interface = cymenixos.applications.structures.tool_interface;
}
