{ cymenixos, ... }:
let
  inherit (cymenixos) cardinality cost port;
in
port {
  adapters = cardinality.multiple "client";
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  inherit (cymenixos.linux.structures.applications) interface;
}
