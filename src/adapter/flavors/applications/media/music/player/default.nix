{ cymenixos, ... }:
let
  inherit (cymenixos)
    cost
    port
    ports
    type
    ;
in
port {
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies = {
    server = type.adapter ports.flavors.applications.media.music.server;
  };
}
