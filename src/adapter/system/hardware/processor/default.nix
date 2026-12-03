{ cymenixos, ... }:
let
  inherit (cymenixos) cost port presence;
in
port {
  adapter_cost = cost.reboot;
  presence = presence.requirement;
  markers = [ cymenixos.authority.machine_marker ];
}
