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
  inherit (ports.flavors.applications.mail) accounts;
in
port {
  adapters = cardinality.list;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies.accounts = type.collection accounts;
  settings = structure "mail submission" {
    default_submitter = field (type.option type.selection) { default = null; };
  };
  interface = structure "mail submission interface" {
    program = field type.text { };
    default_selection = field type.boolean { default = false; };
  };
}
