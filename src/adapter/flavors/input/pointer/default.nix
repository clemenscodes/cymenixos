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
  switches = type.option type.boolean;
  acceleration = option [
    "adaptive_profile"
    "flat_profile"
  ];
  handedness = option [
    "right_hand"
    "left_hand"
  ];
  click_methods = option [
    "button_areas"
    "finger_count"
  ];
  switch_field = field switches { default = null; };
  typing = structure "pointer typing" { suppression = switch_field; };
  middle_button = structure "pointer middle button" {
    emulation = switch_field;
  };
  click = structure "pointer click" {
    method = field click_methods { default = null; };
  };
  typing_interface = structure "pointer typing interface" {
    suppression = field switches { };
  };
  middle_button_interface = structure "pointer middle button interface" {
    emulation = field switches { };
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
    natural_scrolling = switch_field;
    tapping = switch_field;
    handedness = field handedness { default = null; };
    typing = field typing { default = { }; };
    middle_button = field middle_button { default = { }; };
    click = field click { default = { }; };
  };
  interface = structure "pointer interface" {
    acceleration = field acceleration { };
    natural_scrolling = field switches { };
    tapping = field switches { };
    handedness = field handedness { };
    typing = field typing_interface { };
    middle_button = field middle_button_interface { };
    click = field click_interface { };
  };
}
