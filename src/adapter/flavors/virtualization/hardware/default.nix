{ cymenixos, ... }:
let
  inherit (cymenixos)
    authority
    cardinality
    cost
    port
    ;
in
port {
  adapters = cardinality.list;
  adapter_cost = cost.reboot;
  markers = [ authority.machine_marker ];
}
