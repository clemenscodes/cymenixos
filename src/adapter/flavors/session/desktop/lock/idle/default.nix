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
  inherit (ports.flavors) session;
  inherit (cymenixos.process.structures) duration;
  warning = structure "idle warning" {
    delay = field duration { };
    message = field type.text { };
  };
  dimming = structure "idle dimming" {
    delay = field duration { };
    reduction = field type.integer { };
    warning = option_field warning;
  };
  lock = structure "idle lock" {
    delay = field duration { };
    warning = option_field warning;
  };
  display = structure "idle display" {
    delay = field duration { };
  };
  suspension = structure "idle suspension" {
    delay = field duration { };
    playback_exception = field type.boolean { default = false; };
  };
  stages = structure "idle stages" {
    dimming = option_field dimming;
    lock = option_field lock;
    display = option_field display;
    suspension = option_field suspension;
  };
  sleep = structure "idle sleep" {
    lock = field type.boolean { default = false; };
  };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies = {
    login = type.option (type.adapter session.login);
    screen = type.option (type.adapter session.desktop.lock.screen);
    desktop = type.option (type.adapter session.desktop);
    notifications = type.option (type.adapter session.desktop.notifications);
    panels = type.map (type.adapter session.desktop.panel);
    backlight = type.option (type.adapter ports.flavors.display.backlight);
  };
  settings = structure "idle" {
    stages = field stages { default = { }; };
    sleep = field sleep { default = { }; };
  };
}
