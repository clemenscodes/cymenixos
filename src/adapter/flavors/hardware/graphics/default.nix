{ cymenixos, ... }:
let
  inherit (cymenixos) cardinality cost port;
in
port {
  adapters = cardinality.multiple "device";
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.machine_marker ];
}
