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
  adapter_cost = cost.reboot;
  entry = "share";
  markers = [ core.authority.machine_marker ];
  settings = structure "share" {
    mount_point = structure.field type.text { };
    tag = structure.field type.text { };
  };
}
