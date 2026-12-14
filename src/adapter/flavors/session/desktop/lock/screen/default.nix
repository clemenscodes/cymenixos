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
  inherit (cymenixos.process.structures) duration;
  label_size = option_field type.integer;
  background = structure "lock screen background" {
    picture = field (type.option (type.enumeration [ "random_wallpaper" ])) {
      default = null;
    };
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
    account_name = field type.boolean { default = false; };
  };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies = {
    theme = type.option (type.adapter appearance.theme);
    fonts.text = type.option (type.adapter appearance.fonts.text);
    region = type.option (type.adapter ports.flavors.region);
  };
  settings = structure "lock screen" {
    appearance = field cymenixos.appearance.structures.exception { default = { }; };
    region = field (type.option cymenixos.region.structures.exception) {
      default = { };
    };
    grace = field duration { default.milliseconds = 0; };
    cursor = field type.boolean { default = true; };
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
