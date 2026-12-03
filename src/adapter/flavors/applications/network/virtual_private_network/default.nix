{ cymenixos, ... }:
let
  inherit (cymenixos)
    cost
    port
    ports
    type
    ;
  inherit (ports.flavors) network;
in
port {
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies.virtual_private_network = type.adapter network.virtual_private_network;
}
