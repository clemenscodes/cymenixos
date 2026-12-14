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
  inherit (cymenixos.desktop.structures) chord key_binding;
  inherit (cymenixos.process.structures) invocation;
  chords = structure "dictation chords" {
    toggling = option_field chord;
    cancellation = option_field chord;
  };
  targets = type.enumeration [
    "clipboard"
    "typing"
    "pasting"
  ];
  output = structure "dictation output" {
    target = option_field targets;
  };
  notifications = structure "dictation notifications" {
    start = option_field type.boolean;
    stop = option_field type.boolean;
    transcription = option_field type.boolean;
  };
  transcription = structure "dictation transcription" {
    punctuation = option_field type.boolean;
    translation = option_field type.boolean;
  };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies.region = type.option (type.adapter ports.flavors.region);
  settings = structure "dictation" {
    chords = field chords { default = { }; };
    output = field output { default = { }; };
    notifications = field notifications { default = { }; };
    transcription = field transcription { default = { }; };
    language = option_field type.text;
    region = field (type.option cymenixos.region.structures.exception) {
      default = { };
    };
  };
  interface = structure "dictation interface" {
    status = field invocation { };
    key_bindings = list_field key_binding;
  };
}
