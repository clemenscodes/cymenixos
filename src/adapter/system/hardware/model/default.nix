{ cymenixos, ... }:
let
  inherit (cymenixos) cost port presence;
in
port {
  adapter_cost = cost.reboot;
  presence = presence.option;
  markers = [ cymenixos.authority.machine_marker ];
}
