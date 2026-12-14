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
  inherit (ports.flavors) network region session;
  startup = structure "virtual private network startup" {
    minimization = option_field type.boolean;
  };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies = {
    virtual_private_network = type.adapter network.virtual_private_network;
    region = type.option (type.adapter region);
    notifications = type.option (type.adapter session.desktop.notifications);
    panels = type.map (type.adapter session.desktop.panel);
  };
  settings = structure "virtual private network" {
    startup = field startup { default = { }; };
    notifications = option_field type.boolean;
    region = field (type.option cymenixos.region.structures.exception) {
      default = { };
    };
  };
}
