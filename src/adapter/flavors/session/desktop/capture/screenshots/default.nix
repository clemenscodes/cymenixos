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
  inherit (structure) field list_field option_field;
  inherit (ports.flavors) appearance;
  inherit (cymenixos.desktop.structures) chord key_binding;
  formats = type.enumeration [
    "png"
    "jpeg"
    "ppm"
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
    area = field type.boolean { default = false; };
    display = field type.boolean { default = false; };
  };
in
port {
  adapters = cardinality.list;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies = {
    theme = type.option (type.adapter appearance.theme);
  };
  settings = structure "screenshots" {
    appearance = field cymenixos.appearance.structures.exception { default = { }; };
    chords = field chords { default = { }; };
    file = field file { default = { }; };
    clipboard = field clipboard { default = { }; };
  };
  interface = structure "screenshots interface" {
    key_bindings = list_field key_binding;
  };
}
