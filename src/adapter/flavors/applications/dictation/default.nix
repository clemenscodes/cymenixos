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
  inherit (cymenixos.desktop.structures) chord;
  inherit (cymenixos.process.structures) invocation;
  chords = structure "dictation chords" {
    toggle = option_field chord;
    cancellation = option_field chord;
  };
  targets = type.enumeration [
    "clipboard"
    "typing"
    "pasting"
  ];
  presences = type.enumeration [
    "presence"
    "absence"
  ];
  output = structure "dictation output" {
    target = option_field targets;
  };
  notifications = structure "dictation notifications" {
    start = option_field presences;
    stop = option_field presences;
    transcription = option_field presences;
  };
  transcription = structure "dictation transcription" {
    punctuation = option_field presences;
    translation = option_field presences;
  };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies = {
    region = type.option (type.adapter ports.flavors.region);
    graphics = type.map (type.adapter ports.flavors.hardware.graphics);
  };
  settings = structure "dictation" {
    chords = field chords { default = { }; };
    output = field output { default = { }; };
    notifications = field notifications { default = { }; };
    transcription = field transcription { default = { }; };
    language = option_field type.text;
    region = field cymenixos.region.structures.exception { default = { }; };
  };
  interface = structure "dictation interface" {
    status = field invocation { };
  };
}
