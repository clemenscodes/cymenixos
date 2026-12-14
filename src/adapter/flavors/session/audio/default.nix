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
  inherit (cymenixos.process.structures) invocation;
  inherit (cymenixos.applications.structures) application;
  period = structure "session audio period" {
    size = field type.integer { default = 1024; };
    minimum = field type.integer { default = 32; };
    maximum = field type.integer { default = 2048; };
  };
  clock = structure "session audio clock" {
    rate = field type.integer { default = 48000; };
    period = field period { default = { }; };
    allowed_rates = field (type.list type.integer) { default = [ 48000 ]; };
  };
  output = structure "session audio output" {
    device = field type.text { };
    title = field type.text { };
  };
  volume = structure "session audio volume" {
    increment = field type.integer { default = 5; };
    limit = field (type.option type.integer) { default = null; };
  };
  volume_actions = structure "session audio volume actions" {
    raising = field invocation { };
    lowering = field invocation { };
    muting = field invocation { };
  };
  volume_interface = structure "session audio volume interface" {
    sink = field volume_actions { };
    source = field volume_actions { };
  };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  settings = structure "session audio" {
    clock = field clock { default = { }; };
    outputs = field (type.list output) { default = [ ]; };
    mixer = field (type.option type.derivation) { default = null; };
    volume = field volume { default = { }; };
  };
  interface = structure "session audio interface" {
    mixer = field (type.option application) { default = null; };
    output_switch = field (type.option invocation) { default = null; };
    volume = field volume_interface { };
  };
}
