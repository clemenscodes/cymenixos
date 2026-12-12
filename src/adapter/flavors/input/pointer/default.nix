{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    port
    structure
    type
    ;
  inherit (structure) field;
  option = values: type.option (type.enumeration values);
  presences = option [
    "presence"
    "absence"
  ];
  acceleration = option [
    "adaptive_profile"
    "flat_profile"
  ];
  scrolling = option [
    "natural_scrolling"
    "traditional_scrolling"
  ];
  handedness = option [
    "right_hand"
    "left_hand"
  ];
  click_methods = option [
    "button_areas"
    "finger_count"
  ];
  presence_field = field presences { default = null; };
  typing = structure "pointer typing" { suppression = presence_field; };
  middle_button = structure "pointer middle button" {
    emulation = presence_field;
  };
  click = structure "pointer click" {
    method = field click_methods { default = null; };
  };
  typing_interface = structure "pointer typing interface" {
    suppression = field presences { };
  };
  middle_button_interface = structure "pointer middle button interface" {
    emulation = field presences { };
  };
  click_interface = structure "pointer click interface" {
    method = field click_methods { };
  };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  settings = structure "pointer" {
    acceleration = field acceleration { default = null; };
    scrolling = field scrolling { default = null; };
    tapping = presence_field;
    handedness = field handedness { default = null; };
    typing = field typing { default = { }; };
    middle_button = field middle_button { default = { }; };
    click = field click { default = { }; };
  };
  interface = structure "pointer interface" {
    acceleration = field acceleration { };
    scrolling = field scrolling { };
    tapping = field presences { };
    handedness = field handedness { };
    typing = field typing_interface { };
    middle_button = field middle_button_interface { };
    click = field click_interface { };
  };
}
