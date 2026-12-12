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
  inherit (ports.flavors.applications.files) directories;
  track_playbacks = type.enumeration [
    "selection"
    "mixture"
  ];
  audio = structure "player audio" {
    tracks = field track_playbacks { default = "selection"; };
  };
  screenshot_directories = type.enumeration [
    "collection"
    "working_directory"
  ];
  screenshots = structure "player screenshots" {
    directory = field screenshot_directories { default = "collection"; };
  };
  language_sources = type.enumeration [
    "region"
    "absence"
  ];
in
port {
  adapters = cardinality.list;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies = {
    theme = type.option (type.adapter appearance.theme);
    fonts.text = type.option (type.adapter appearance.fonts.text);
    directories = type.option (type.adapter directories);
    region = type.option (type.adapter region);
  };
  settings = structure "player" {
    default_player = field (type.option type.selection) { default = null; };
    appearance = field exception { default = { }; };
    audio = field audio { default = { }; };
    screenshots = field screenshots { default = { }; };
    languages = field language_sources { default = "region"; };
  };
  interface = cymenixos.linux.structures.applications.tool_interface;
}
