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
  inherit (cymenixos.process.structures) duration;
  inherit (ports.flavors.applications.mail) accounts;
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies.accounts = type.collection accounts;
  settings = structure "mail synchronization" {
    mailbox_directory = field type.text { default = ".local/share/mail"; };
    interval = field duration { default.milliseconds = 600000; };
  };
  interface = structure "mail synchronization interface" {
    mailbox_directory = field type.text { };
    submission_program = field type.text { };
  };
}
