{ cymenixos, ... }:
let
  inherit (cymenixos)
    authority
    cardinality
    cost
    port
    structure
    type
    ;
  inherit (structure) field list_field;
  publication = type.enumeration [
    "addresses"
    "account_services"
    "domain"
    "hardware_information"
    "workstation"
  ];
  protocol = type.enumeration [
    "internet_protocol_version_4"
    "internet_protocol_version_6"
  ];
  domains = structure "discovery domains" {
    name = field type.text { default = "local"; };
    browsing = list_field type.text;
  };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ authority.machine_marker ];
  settings = structure "discovery" {
    publications = list_field publication;
    reflection = field type.boolean { default = false; };
    domains = field domains { default = { }; };
    protocols = field (type.list protocol) {
      default = [
        "internet_protocol_version_4"
        "internet_protocol_version_6"
      ];
    };
    interfaces = list_field type.text;
  };
}
