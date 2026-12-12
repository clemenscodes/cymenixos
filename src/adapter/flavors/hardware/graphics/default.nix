{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    generation
    port
    structure
    type
    ;
  inherit (structure) field list_field option_field;
  presences = type.enumeration [
    "presence"
    "absence"
  ];
  commands = structure "graphics commands" {
    load = option_field type.text;
  };
in
port {
  adapters = cardinality.multiple "device";
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.machine_marker ];
  interface = structure "graphics interface" {
    session_variables = list_field generation.structures.session_variable;
    vulkan = field presences { };
    commands = field commands { default = { }; };
  };
}
