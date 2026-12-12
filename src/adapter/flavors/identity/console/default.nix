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
  inherit (structure) field;
  keyboard_exception = cymenixos.input.structures.exception.fields.keyboard.type;
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.machine_marker ];
  dependencies.keyboard = type.map (type.adapter ports.flavors.input.keyboard);
  settings = structure "console" {
    keyboard = field keyboard_exception { default = { }; };
  };
}
