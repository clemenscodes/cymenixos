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
  host = structure "host" {
    address = field type.text { };
    key_alias = option_field type.text;
    account = option_field type.text;
    identity = field identity { default = { }; };
    fallback = field (type.option fallback) { default = null; };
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
