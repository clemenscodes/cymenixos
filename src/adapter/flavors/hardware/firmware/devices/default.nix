{ cymenixos, ... }:
let
  inherit (cymenixos) cardinality cost port;
in
port {
  adapters = cardinality.list;
  adapter_cost = cost.reboot;
  markers = [ cymenixos.authority.machine_marker ];
}
