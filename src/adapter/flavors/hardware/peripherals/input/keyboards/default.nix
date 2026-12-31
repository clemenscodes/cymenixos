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
  command = type.list type.text;
  profile_commands = structure "keyboard profile commands" {
    listing = field command { };
    forward_switch = field command { };
    backward_switch = field command { };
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
