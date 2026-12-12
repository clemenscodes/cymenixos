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
  inherit (cymenixos.process.structures) duration;
  presences = type.enumeration [
    "presence"
    "absence"
  ];
  label_size = option_field type.integer;
  background = structure "lock screen background" {
    picture = field (type.enumeration [
      "absence"
      "random_wallpaper"
    ]) { default = "absence"; };
  };
  clock = structure "lock screen clock" {
    size = label_size;
  };
  date = structure "lock screen date" {
    format = option_field type.text;
    size = label_size;
  };
  keyboard_layout = structure "lock screen keyboard layout" {
    size = label_size;
  };
  placeholder = structure "lock screen placeholder" {
    text = option_field type.text;
    account_name = field presences { default = "absence"; };
  };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies = {
    theme = type.option (type.adapter appearance.theme);
    fonts.text = type.option (type.adapter appearance.fonts.text);
    directories = type.option (type.adapter directories);
    region = type.option (type.adapter ports.flavors.region);
  };
  settings = structure "lock screen" {
    appearance = field cymenixos.appearance.structures.exception { default = { }; };
    region = field cymenixos.region.structures.exception { default = { }; };
    grace = field duration { default.milliseconds = 0; };
    cursor = field presences { default = "presence"; };
    background = field background { default = { }; };
    clock = option_field clock;
    date = option_field date;
    keyboard_layout = option_field keyboard_layout;
    placeholder = field placeholder { default = { }; };
  };
  interface = structure "lock screen interface" {
    command = field type.text { };
  };
}
