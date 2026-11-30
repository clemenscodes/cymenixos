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
in
port {
  adapter_cost = cost.activation;
  presence = presence.option;
  markers = [ core.authority.machine_marker ];
  settings = structure "locale" { language_tag = field type.text { }; };
}
