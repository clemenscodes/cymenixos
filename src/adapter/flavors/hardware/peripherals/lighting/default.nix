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
  inherit (structure) field list_field;
  inherit (cymenixos.appearance.structures) exception;
  directions = type.enumeration [
    "left"
    "right"
    "top"
    "bottom"
    "horizontal_axis"
    "vertical_axis"
  ];
  percentage = type.option type.integer;
  controller = structure "lighting controller" {
    name = field type.text { };
    serial = field (type.option type.text) { default = null; };
  };
  look = structure "lighting look" {
    effect = field type.text { };
    colors = list_field type.text;
    speed_percent = field percentage { default = null; };
    brightness_percent = field percentage { default = null; };
    direction = field (type.option directions) { default = null; };
  };
  looks = structure "lighting looks" {
    illumination = field look { };
    darkness = field (type.option look) { default = null; };
  };
  zone = structure "lighting zone" {
    name = field type.text { };
    size = field type.integer { };
  };
  device = structure "lighting device" {
    controller = field controller { };
    looks = field looks { };
    zones = field (type.map zone) { default = { }; };
  };
  time = structure "lighting time" {
    hour = field type.integer { };
    minute = field type.integer { default = 0; };
  };
  schedule = structure "lighting schedule" {
    illumination = field (type.option time) { default = null; };
    darkness = field (type.option time) { default = null; };
  };
  commands = structure "lighting commands" {
    status = field type.text { };
    toggle = field type.text { };
    brightness = field type.text { };
  };
in
port {
  adapters = cardinality.list;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.machine_marker ];
  dependencies.theme = type.option (type.adapter ports.flavors.appearance.theme);
  settings = structure "lighting" {
    devices = field (type.map device) { default = { }; };
    schedule = field schedule { default = { }; };
    appearance = field exception { default = { }; };
  };
  interface = structure "lighting interface" {
    commands = field commands { };
  };
}
