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
  clock = structure "session audio clock" {
    rate = field type.integer { default = 48000; };
    quantum = field type.integer { default = 1024; };
    allowed_rates = field (type.list type.integer) { default = [ 48000 ]; };
  };
  output = structure "session audio output" {
    device = field type.text { };
    title = field type.text { };
  };
  socket = structure "session audio socket" {
    protocol = field (type.enumeration [ "pulseaudio" ]) { };
    path = field type.text { };
  };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  settings = structure "session audio" {
    clock = field clock { default = { }; };
    outputs = field (type.list output) { default = [ ]; };
  };
  interface = structure "session audio interface" {
    socket = field socket { };
  };
}
