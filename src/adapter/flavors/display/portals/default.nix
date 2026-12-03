{ cymenixos, ... }:
let
  inherit (cymenixos)
    cost
    port
    presence
    ;
in
port {
  adapter_cost = cost.activation;
  presence = presence.option;
  markers = [ cymenixos.authority.machine_marker ];
}
