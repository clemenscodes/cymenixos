{ core, platform, ... }:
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
  settings = structure "secrets" {
    files = structure.field (type.list platform.structures.secrets.secret) {
      default = [ ];
    };
  };
}
