{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    port
    ports
    structure
    type
    ;
  inherit (structure) field;
  inherit (ports.flavors.applications.development.version_control) forges;
  author = structure "author" {
    name = field type.text { };
    mail_address = field type.text { };
  };
  signature = structure "signature" {
    key = field type.text { };
  };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies = {
    forges = type.map (type.adapter forges);
  };
  settings = structure "version control" {
    author = field (type.option author) { default = null; };
    signature = field (type.option signature) { default = null; };
  };
}
