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
  start = structure "session start" {
    desktop_entry = field type.text { };
    command = field type.text { };
  };
in
port {
  adapters = cardinality.multiple "session";
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.machine_marker ];
  interface = structure "session interface" {
    start = field start { };
  };
}
