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
  integer_field = value: field type.integer { default = value; };
  temperature = structure "night light temperature" {
    minimum = integer_field 1000;
    maximum = integer_field 20000;
    warmth = integer_field 6000;
    increment = integer_field 100;
  };
  brightness = structure "night light brightness" {
    increment = integer_field 1;
  };
  commands = structure "night light commands" {
    temperature = field type.text { };
    identity = field type.text { };
    brightness = field type.text { };
    status = field type.text { };
  };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  settings = structure "night light" {
    temperature = field temperature { default = { }; };
    brightness = field brightness { default = { }; };
  };
  interface = structure "night light interface" {
    temperature = field temperature { };
    brightness = field brightness { };
    commands = field commands { };
  };
}
