{ core, ports, ... }:
let
  inherit (core.module_system)
    cost
    port
    structure
    type
    ;
  inherit (structure) field;
  inherit (core.process.structures) duration;
  inherit (ports.flavors.applications.mail) accounts;
in
port {
  adapter_cost = cost.activation;
  markers = [ core.authority.account_marker ];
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
