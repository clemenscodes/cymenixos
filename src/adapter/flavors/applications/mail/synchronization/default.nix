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
  inherit (structure) field list_field option_field;
  inherit (cymenixos.process.structures) duration;
  inherit (ports.flavors.applications.mail) accounts;
  retention = structure "mail synchronization retention" {
    messages = option_field type.integer;
  };
  notification = structure "mail synchronization notification" {
    summary = option_field type.text;
    body = option_field type.text;
  };
  announcement = structure "mail synchronization announcement" {
    summary = field type.text { };
    body = option_field type.text;
  };
  push = structure "mail synchronization push" {
    folders = list_field type.text;
    notification = field notification { default = { }; };
  };
in
port {
  adapters = cardinality.list;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies.accounts = type.collection accounts;
  settings = structure "mail synchronization" {
    default_synchronizer = field (type.option type.selection) { default = null; };
    mailbox_directory = option_field type.text;
    interval = field duration { default.milliseconds = 600000; };
    retention = field retention { default = { }; };
    push = field push { default = { }; };
  };
  interface = structure "mail synchronization interface" {
    mailbox_directory = field type.text { };
    announcement = option_field announcement;
    default_selection = field type.boolean { default = false; };
  };
}
