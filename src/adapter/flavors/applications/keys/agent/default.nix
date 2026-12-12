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
  inherit (cymenixos.linux.structures.applications) sockets forwardings;
  presences = type.enumeration [
    "presence"
    "absence"
  ];
  public_key = structure "public key" {
    file = field type.text { };
    fingerprint = field type.text { };
  };
  smart_card = structure "agent smart card" {
    presence = option_field presences;
  };
  programs = structure "agent programs" {
    signature = field type.text { };
    encryption = field type.text { };
  };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies = {
    smart_card = type.option (
      type.adapter ports.flavors.security.tokens.smart_card
    );
    authentication = type.option (
      type.adapter ports.flavors.session.desktop.authentication
    );
  };
  settings = structure "agent" {
    trusted_keys = list_field public_key;
    smart_card = field smart_card { default = { }; };
    forwardings = field forwardings { default = { }; };
  };
  interface = structure "agent interface" {
    programs = field programs { };
    sockets = field sockets { };
  };
}
