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
  inherit (structure) field option_field;
  inherit (cymenixos.process.structures) invocation;
  presences = type.enumeration [
    "presence"
    "absence"
  ];
in
port {
  adapters = cardinality.list;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies = {
    theme = type.option (type.adapter ports.flavors.appearance.theme);
    notifications = type.option (
      type.adapter ports.flavors.session.desktop.notifications
    );
  };
  settings = structure "assistant" {
    appearance = field cymenixos.appearance.structures.exception { default = { }; };
    instructions = field (type.option type.text) { default = null; };
    notifications = option_field presences;
  };
  interface = structure "assistant interface" {
    agent_server = field (type.option invocation) { default = null; };
  };
}
