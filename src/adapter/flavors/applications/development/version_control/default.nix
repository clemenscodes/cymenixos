{ core, ports, ... }:
let
  inherit (core.module_system)
    cost
    port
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
  adapter_cost = cost.activation;
  markers = [ core.authority.account_marker ];
  dependencies = {
    forges = type.map (type.adapter forges);
  };
  settings = structure "version control" {
    author = field (type.option author) { default = null; };
    signature = field (type.option signature) { default = null; };
  };
}
