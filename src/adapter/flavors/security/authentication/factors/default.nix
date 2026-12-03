{ cymenixos, ... }:
let
  inherit (cymenixos) cost port;
in
port {
  adapter_cost = cost.activation;
  entry = "factor";
  markers = [ cymenixos.authority.machine_marker ];
}
