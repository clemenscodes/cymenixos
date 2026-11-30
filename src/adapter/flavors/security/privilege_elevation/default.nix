{ core, ... }:
let
  inherit (core.module_system)
    cost
    port
    structure
    type
    ;
  inherit (structure) field;
  groups = structure "privilege elevation groups" {
    confirmation = field type.text { };
    conjunction = field type.text { };
    passage = field type.text { };
  };
in
port {
  adapter_cost = cost.activation;
  markers = [ core.authority.machine_marker ];
  interface = structure "privilege elevation interface" {
    mechanism = field core.permission.structures.mechanism { };
    groups = field groups { };
  };
}
