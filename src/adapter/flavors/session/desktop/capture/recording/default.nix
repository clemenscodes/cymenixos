{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    port
    ports
    type
    ;
  inherit (ports.flavors.applications.files) directories;
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  interface = cymenixos.linux.structures.applications.application;
  dependencies.directories = type.adapter directories;
}
