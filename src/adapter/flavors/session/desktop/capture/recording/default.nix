{ cymenixos, ... }:
let
  inherit (cymenixos)
    cost
    port
    ports
    type
    ;
  inherit (ports.flavors.applications.files) directories;
in
port {
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  interface = cymenixos.linux.structures.applications.application;
  dependencies.directories = type.adapter directories;
}
