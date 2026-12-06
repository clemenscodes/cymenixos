{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    port
    structure
    type
    ;
  inherit (structure) field option_field;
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
  forwardings = structure "forwardings" {
    remote = structure.list_field socket_forwarding;
  };
  host = structure "host" {
    address = field type.text { };
    key_alias = option_field type.text;
    account = option_field type.text;
    identity = field identity { default = { }; };
    fallback = field (type.option fallback) { default = null; };
    forwardings = field forwardings { default = { }; };
  };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  settings = structure "remote shell" {
    hosts = field (type.map host) { default = { }; };
  };
}
