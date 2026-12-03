{ cymenixos, ... }:
let
  inherit (cymenixos) authority cost port;
in
port {
  adapter_cost = cost.reboot;
  markers = [ authority.machine_marker ];
}
