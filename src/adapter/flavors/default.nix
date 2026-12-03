{ cymenixos, ... }:
let
  inherit (cymenixos)
    cost
    port
    presence
    structure
    type
    ;
in
port {
  adapter_cost = cost.reboot;
  entry = "flavor";
  presence = presence.requirement;
  markers = [ cymenixos.authority.machine_marker ];
  collection = structure "flavors" {
    default_flavor = structure.field type.entry { };
  };
}
