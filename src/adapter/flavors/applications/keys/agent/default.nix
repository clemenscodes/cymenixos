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
  inherit (cymenixos.applications.structures) sockets forwardings;
  public_key = structure "public key" {
    file = field type.text { };
    fingerprint = field type.text { };
  };
  smart_card = structure "agent smart card" { };
  programs = structure "agent programs" {
    signature = field type.text { };
    encryption = field type.text { };
  };
in
port {
  adapters = cardinality.list;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies = {
    smart_card = type.option (
      type.adapter ports.flavors.security.tokens.smart_card
    );
  };
  settings = structure "agent" {
    default_agent = field (type.option type.selection) { default = null; };
    trusted_keys = list_field public_key;
    smart_card = field (type.option smart_card) { default = { }; };
    forwardings = field forwardings { default = { }; };
  };
  interface = structure "agent interface" {
    programs = option_field programs;
    sockets = option_field sockets;
    default_selection = field type.boolean { default = false; };
  };
}
