{ cymenixos, ... }:
let
  inherit (cymenixos) cardinality cost port;
in
port {
  adapters = cardinality.required;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.machine_marker ];
  reception.structure = cymenixos.security.structures.authentication.work;
}
