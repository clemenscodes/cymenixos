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
  commands = structure "backlight commands" {
    level = field type.text { };
    setting = field type.text { };
    dimming = field type.text { };
    restoration = field type.text { };
  };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.machine_marker ];
  interface = structure "backlight interface" {
    commands = field commands { };
  };
}
