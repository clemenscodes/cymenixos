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
  controls = structure "audio interface controls" {
    gain_decibels = field (type.option type.integer) { default = null; };
    phantom_power = field (type.option type.boolean) {
      default = null;
    };
    clip_protection = field (type.option type.boolean) {
      default = null;
    };
  };
  input = structure "audio interface input" {
    position = field type.integer { };
    controls = field controls { default = { }; };
  };
  device = structure "audio interface" {
    serial = field type.text { };
    inputs = field (type.map input) { default = { }; };
  };
in
port {
  adapters = cardinality.list;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.machine_marker ];
  settings = structure "audio interfaces" {
    devices = field (type.map device) { default = { }; };
  };
}
