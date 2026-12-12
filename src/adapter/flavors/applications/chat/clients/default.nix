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
  inherit (ports.flavors) appearance region session;
  presences = type.enumeration [
    "presence"
    "absence"
  ];
  features = structure "chat client features" {
    activations = list_field type.text;
    deactivations = list_field type.text;
  };
  command_line = structure "chat client command line" {
    arguments = list_field type.text;
    features = field features { default = { }; };
  };
in
port {
  adapters = cardinality.list;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies = {
    theme = type.option (type.adapter appearance.theme);
    region = type.option (type.adapter region);
    notifications = type.option (type.adapter session.desktop.notifications);
    panels = type.map (type.adapter session.desktop.panel);
  };
  settings = structure "chat clients" {
    appearance = field cymenixos.appearance.structures.exception { default = { }; };
    region = field cymenixos.region.structures.exception { default = { }; };
    notifications = option_field presences;
  };
  inherit (cymenixos.linux.structures.applications) interface;
}
// {
  structures = { inherit command_line; };
}
