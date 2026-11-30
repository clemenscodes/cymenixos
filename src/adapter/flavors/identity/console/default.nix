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
  keyboard = structure "console keyboard" { layout = field type.text { }; };
in
port {
  adapter_cost = cost.activation;
  presence = presence.option;
  markers = [ core.authority.machine_marker ];
  settings = structure "console" { keyboard = field keyboard { }; };
}
