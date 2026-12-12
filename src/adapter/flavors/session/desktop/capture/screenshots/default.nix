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
  inherit (ports.flavors) appearance;
  inherit (ports.flavors.applications.files) directories;
  inherit (cymenixos.desktop.structures) chord;
  formats = type.enumeration [
    "png"
    "jpeg"
    "ppm"
  ];
  copies = type.enumeration [
    "clipboard_absence"
    "clipboard_presence"
  ];
  chords = structure "screenshots chords" {
    area = option_field chord;
    display = option_field chord;
  };
  file = structure "screenshots file" {
    name = option_field type.text;
    format = field formats { default = "png"; };
  };
  clipboard = structure "screenshots clipboard" {
    area = field copies { default = "clipboard_absence"; };
    display = field copies { default = "clipboard_absence"; };
  };
in
port {
  adapters = cardinality.list;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies = {
    directories = type.adapter directories;
    theme = type.option (type.adapter appearance.theme);
  };
  settings = structure "screenshots" {
    appearance = field cymenixos.appearance.structures.exception { default = { }; };
    chords = field chords { default = { }; };
    file = field file { default = { }; };
    clipboard = field clipboard { default = { }; };
  };
}
