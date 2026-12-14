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
  charge = structure "battery charge" {
    start = field type.integer { };
    stop = field type.integer { };
  };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.machine_marker ];
  settings = structure "battery" {
    charge = field charge { };
    device = field (type.option type.text) { default = null; };
  };
  interface = structure "battery interface" {
    device = field type.text { };
  };
}
