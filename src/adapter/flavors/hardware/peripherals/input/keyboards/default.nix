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
  profile_commands = structure "keyboard profile commands" {
    listing = field type.text { };
    forward_switch = field type.text { };
    backward_switch = field type.text { };
  };
  commands = structure "keyboard commands" {
    profiles = field profile_commands { };
  };
in
port {
  adapters = cardinality.list;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.machine_marker ];
  interface = structure "keyboards interface" {
    commands = field commands { };
  };
}
