{ core, ... }:
let
  inherit (core.module_system)
    cost
    port
    structure
    type
    ;
  inherit (structure) field list_field;
in
port {
  adapter_cost = cost.activation;
  markers = [ core.authority.account_marker ];
  settings = structure "secrets" {
    names = list_field type.text;
  };
  interface = structure "secrets interface" {
    directory = field type.text { };
  };
}
