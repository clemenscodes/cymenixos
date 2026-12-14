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
  inherit (cymenixos.process.structures) duration;
  inherit (cymenixos.desktop.structures) chord key_binding;
  containers = type.enumeration [
    "mkv"
    "mp4"
    "mov"
    "flv"
    "ts"
    "m3u8"
  ];
  outputs = type.enumeration [
    "recording"
    "streaming"
    "replay_buffer"
    "camera"
  ];
  replay_chords = structure "recording replay chords" {
    buffer = option_field chord;
    preservation = option_field chord;
  };
  chords = structure "recording chords" {
    application = option_field chord;
    recording = option_field chord;
    streaming = option_field chord;
    replay = field replay_chords { default = { }; };
    camera = option_field chord;
  };
  dimensions = structure "recording dimensions" {
    width = field type.integer { };
    height = field type.integer { };
  };
  resolution = structure "recording resolution" {
    base = option_field dimensions;
    output = option_field dimensions;
  };
  video = structure "recording video" {
    rate = option_field type.integer;
    resolution = field resolution { default = { }; };
  };
  file = structure "recording file" {
    container = option_field containers;
  };
  replay = structure "recording replay" {
    duration = field duration { };
  };
  start = structure "recording start" {
    outputs = list_field outputs;
  };
in
port {
  adapters = cardinality.list;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  interface = structure "recording interface" (
    cymenixos.applications.structures.application.fields
    // {
      key_bindings = list_field key_binding;
    }
  );
  dependencies = {
    theme = type.option (type.adapter appearance.theme);
    fonts.text = type.option (type.adapter appearance.fonts.text);
  };
  settings = structure "recording" {
    appearance = field cymenixos.appearance.structures.exception { default = { }; };
    chords = field chords { default = { }; };
    video = field video { default = { }; };
    file = field file { default = { }; };
    replay = option_field replay;
    start = field start { default = { }; };
  };
}
