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
  stages = type.enumeration [
    "stable_release"
    "testing_release"
  ];
  catalog = structure "firmware catalog" {
    stage = field stages { default = "stable_release"; };
  };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.machine_marker ];
  settings = structure "firmware updates" {
    catalog = field catalog { default = { }; };
  };
}
