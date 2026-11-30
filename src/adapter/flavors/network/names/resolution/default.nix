{ core, ... }:
let
  inherit (core.module_system)
    cost
    port
    structure
    type
    ;
in
port {
  adapter_cost = cost.activation;
  markers = [ core.authority.machine_marker ];
  settings = structure "resolution" {
    nameservers = structure.list_field type.text;
  };
  interface = structure "resolution interface" {
    record_program = structure.field type.text { };
  };
}
