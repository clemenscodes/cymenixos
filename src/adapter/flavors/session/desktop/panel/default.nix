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
  inherit (ports.flavors)
    appearance
    applications
    session
    ;
  inherit (cymenixos.process.structures) duration;
  inherit (cymenixos.desktop.structures) chord;
  level_chords = structure "panel level chords" {
    increment = option_field chord;
    decrement = option_field chord;
  };
  chords = structure "panel chords" {
    launcher = option_field chord;
    power_menu = option_field chord;
    notification_center = option_field chord;
    emoji_picker = option_field chord;
  };
  night_light_chords = structure "panel night light chords" {
    brightness = field level_chords { default = { }; };
    temperature = field level_chords { default = { }; };
    warmth = option_field chord;
    display = option_field chord;
    reset = option_field chord;
  };
  night_light = structure "panel night light" {
    chords = field night_light_chords { default = { }; };
  };
  lock = structure "panel power menu lock" {
    delay = field duration { };
  };
  power_menu = structure "panel power menu" {
    lock = option_field lock;
  };
  battery_levels = structure "panel battery levels" {
    warning = option_field type.integer;
    danger = option_field type.integer;
  };
  battery = structure "panel battery" {
    levels = field battery_levels { default = { }; };
  };
  temperature = structure "panel temperature" {
    sensor = option_field type.text;
    danger = option_field type.integer;
  };
  power_supply = structure "panel power supply" {
    sensor = option_field type.text;
  };
  clock = structure "panel clock" {
    time = option_field type.text;
    date = option_field type.text;
  };
  mail = structure "panel mail" {
    client = option_field (type.list type.text);
  };
  audio = structure "panel audio" {
    mixer = option_field (type.list type.text);
  };
  graphics_load = structure "panel graphics load" {
    monitor = option_field (type.list type.text);
  };
  taskbar = structure "panel taskbar" {
    exclusions = list_field type.text;
  };
in
port {
  adapters = cardinality.list;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies = {
    theme = type.option (type.adapter appearance.theme);
    icons = type.option (type.adapter appearance.icons);
    cursor = type.option (type.adapter appearance.cursor);
    fonts = {
      monospace = type.option (type.adapter appearance.fonts.monospace);
      text = type.option (type.adapter appearance.fonts.text);
      symbols = type.option (type.adapter appearance.fonts.symbols);
    };
    region = type.option (type.adapter ports.flavors.region);
    audio = type.option (type.adapter session.audio);
    night_light = type.option (type.adapter session.desktop.night_light);
    backlight = type.option (type.adapter ports.flavors.display.backlight);
    battery = type.option (type.adapter ports.flavors.hardware.battery);
    login = type.option (type.adapter session.login);
    notifications = type.option (type.adapter session.desktop.notifications);
    mail = {
      clients = type.map (type.adapter applications.mail.clients);
      synchronization = type.map (type.adapter applications.mail.synchronization);
    };
  };
  settings = structure "panel" {
    appearance = field cymenixos.appearance.structures.exception {
      default = { };
    };
    region = field (type.option cymenixos.region.structures.exception) {
      default = { };
    };
    chords = field chords { default = { }; };
    night_light = field night_light { default = { }; };
    power_menu = field power_menu { default = { }; };
    battery = field battery { default = { }; };
    temperature = field temperature { default = { }; };
    power_supply = field power_supply { default = { }; };
    clock = field clock { default = { }; };
    mail = field mail { default = { }; };
    audio = field audio { default = { }; };
    graphics_load = field graphics_load { default = { }; };
    taskbar = field taskbar { default = { }; };
    notifications = field cymenixos.desktop.structures.notifications {
      default = { };
    };
  };
  interface = structure "panel interface" {
    notifications = option_field cymenixos.desktop.structures.notification_service;
    tray = field type.boolean { };
    key_bindings = list_field cymenixos.desktop.structures.key_binding;
  };
}
