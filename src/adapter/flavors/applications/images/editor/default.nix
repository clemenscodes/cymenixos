{ cymenixos, ... }:
let
  inherit (cymenixos) cost port;
in
port {
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  inherit (cymenixos.linux.structures.applications) interface;
}
