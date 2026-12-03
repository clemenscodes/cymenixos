{ cymenixos, ... }:
let
  inherit (cymenixos)
    cost
    port
    presence
    ;
in
port {
  entry = "session";
  adapter_cost = cost.activation;
  presence = presence.option;
  markers = [ cymenixos.authority.machine_marker ];
}
