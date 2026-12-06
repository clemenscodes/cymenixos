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
  inherit (cymenixos.process.structures) duration;
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.machine_marker ];
  settings = structure "realtime priority" {
    ceiling = field type.integer { default = 20; };
    time_bound = field duration { default.milliseconds = 200; };
  };
  interface = structure "realtime priority interface" {
    ceiling = field type.integer { };
    time_bound = field duration { };
  };
}
