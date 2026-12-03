{ cymenixos, ... }:
let
  inherit (cymenixos)
    cost
    port
    structure
    type
    ;
in
port {
  adapter_cost = cost.reboot;
  entry = "share";
  markers = [ cymenixos.authority.machine_marker ];
  settings = structure "share" {
    mount_point = structure.field type.text { };
    tag = structure.field type.text { };
  };
}
