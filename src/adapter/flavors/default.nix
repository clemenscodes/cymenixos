{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    port
    structure
    type
    ;
in
port {
  adapters = cardinality.multiple "flavor";
  adapter_cost = cost.reboot;
  markers = [ cymenixos.authority.machine_marker ];
  collection = structure "flavors" {
    default_flavor = structure.field type.entry { };
  };
}
