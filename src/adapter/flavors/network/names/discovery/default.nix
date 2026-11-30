{ core, ... }:
let
  inherit (core.module_system)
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
  markers = [ core.authority.machine_marker ];
  settings = structure "discovery" {
    publications = structure.list_field publication;
  };
}
