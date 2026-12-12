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
  presences = type.enumeration [
    "presence"
    "absence"
  ];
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
    playback_exception = field presences { default = "absence"; };
  };
  stages = structure "idle stages" {
    dimming = option_field dimming;
    lock = option_field lock;
    display = option_field display;
    suspension = option_field suspension;
  };
  sleep = structure "idle sleep" {
    lock = field presences { default = "absence"; };
  };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies = {
    login = type.adapter session.login;
    screen = type.adapter session.desktop.lock.screen;
    desktop = type.option (type.adapter session.desktop);
    notifications = type.option (type.adapter session.desktop.notifications);
    panels = type.map (type.adapter session.desktop.panel);
  };
  settings = structure "idle" {
    stages = field stages { default = { }; };
    sleep = field sleep { default = { }; };
  };
}
