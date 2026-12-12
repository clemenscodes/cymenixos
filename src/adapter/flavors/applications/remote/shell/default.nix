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
  presences = type.enumeration [
    "presence"
    "absence"
  ];
  offerings = type.enumeration [
    "inclusion"
    "exclusivity"
  ];
  identity = structure "identity" {
    file = option_field type.text;
    offering = field offerings { default = "inclusion"; };
  };
  fallback = structure "fallback" {
    condition = field type.text { };
    address = field type.text { };
  };
  socket_forwarding = structure "socket forwarding" {
    host_socket = field type.text { };
    local_socket = field type.text { };
  };
  key_forwardings = structure "key forwardings" {
    agent = option_field presences;
    card = option_field presences;
  };
  forwardings = structure "forwardings" {
    remote = list_field socket_forwarding;
    agent = option_field presences;
    keys = field key_forwardings { default = { }; };
  };
  inherit (ports.flavors.applications) keys;
  keep_alive = structure "keep alive" {
    interval = option_field duration;
  };
  connection_fields = {
    port = option_field type.integer;
    account = option_field type.text;
    identity = field identity { default = { }; };
    jump = option_field type.text;
    keep_alive = field keep_alive { default = { }; };
    forwardings = field forwardings { default = { }; };
  };
  host = structure "host" (
    connection_fields
    // {
      address = field type.text { };
      key_alias = option_field type.text;
      fallback = field (type.option fallback) { default = null; };
    }
  );
  connection_defaults = structure "connection defaults" connection_fields;
  agent = structure "agent" {
    key_lifetime = option_field duration;
  };
in
port {
  adapters = cardinality.list;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies.keys = {
    agent = type.option (type.adapter keys.agent);
    card = type.option (type.adapter keys.card);
  };
  settings = structure "remote shell" {
    hosts = field (type.map host) { default = { }; };
    defaults = field connection_defaults { default = { }; };
    agent = option_field agent;
  };
  interface = structure "remote shell interface" {
    aliases = list_field type.text;
  };
}
