{ cymenixos, ... }:
let
  inherit (cymenixos)
    authority
    cost
    port
    presence
    ;
in
port {
  adapter_cost = cost.activation;
  presence = presence.option;
  markers = [ authority.machine_marker ];
}
