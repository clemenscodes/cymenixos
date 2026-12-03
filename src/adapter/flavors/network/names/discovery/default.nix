{ cymenixos, ... }:
let
  inherit (cymenixos)
    authority
    cost
    port
    structure
    type
    ;
  publication = type.enumeration [
    "addresses"
    "account_services"
  ];
in
port {
  adapter_cost = cost.activation;
  markers = [ authority.machine_marker ];
  settings = structure "discovery" {
    publications = structure.list_field publication;
  };
}
