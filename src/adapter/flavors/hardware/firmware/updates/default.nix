{ core, ... }:
let
  inherit (core.module_system)
    cost
    port
    presence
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
  adapter_cost = cost.activation;
  presence = presence.option;
  markers = [ core.authority.machine_marker ];
  settings = structure "firmware updates" {
    catalog = field catalog { default = { }; };
  };
}
