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
  settings = structure "keyring" {
    services = structure.field (type.list type.text) { default = [ "login" ]; };
  };
}
