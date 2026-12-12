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
  inherit (ports.flavors) region session;
  presences = type.enumeration [
    "presence"
    "absence"
  ];
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies = {
    region = type.option (type.adapter region);
    notifications = type.option (type.adapter session.desktop.notifications);
    panels = type.map (type.adapter session.desktop.panel);
  };
  settings = structure "connections" {
    notifications = option_field presences;
    region = field cymenixos.region.structures.exception { default = { }; };
  };
}
