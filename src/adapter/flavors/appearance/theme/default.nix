{ core, ... }:
let
  inherit (core.module_system)
    cost
    port
    structure
    type
    ;
  inherit (structure) field;
  inherit (core.appearance) mode structures;
in
port {
  adapter_cost = cost.activation;
  markers = [ core.authority.account_marker ];
  interface = structure "theme interface" {
    name = field type.text { };
    mode = field mode { };
    palette = field structures.palette { };
  };
}
