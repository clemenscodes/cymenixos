{ cymenixos, ... }:
let
  inherit (cymenixos)
    authority
    cardinality
    cost
    port
    process
    structure
    type
    ;
  inherit (structure) field;
  inherit (process.structures) invocation;
  session_interface = structure "message bus session" {
    activation = field invocation { };
    socket = field type.text { };
    variables = field (type.map type.text) { };
    private_bus = field invocation { };
  };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.reboot;
  markers = [ authority.machine_marker ];
  interface = structure "message bus interface" {
    session = field session_interface { };
  };
}
