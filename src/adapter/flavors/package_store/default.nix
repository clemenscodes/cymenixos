{ core, ... }:
let
  inherit (core.module_system)
    cost
    port
    presence
    structure
    type
    ;
  inherit (structure) list_field;
in
port {
  adapter_cost = cost.activation;
  presence = presence.option;
  markers = [ core.authority.machine_marker ];
  settings = structure "package store" {
    substituters = list_field type.text;
    public_keys = list_field type.text;
  };
}
