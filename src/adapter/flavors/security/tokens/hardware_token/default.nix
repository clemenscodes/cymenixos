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
  inherit (ports.flavors.session) desktop;
  presences = type.enumeration [
    "presence"
    "absence"
  ];
in
port {
  adapters = cardinality.list;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.machine_marker ];
  dependencies = {
    notifications = type.map (type.adapter desktop.notifications);
    panels = type.map (type.adapter desktop.panel);
  };
  settings = structure "hardware token" {
    notifications = structure.option_field presences;
  };
  interface = structure "hardware token interface" {
    pkcs11_module = structure.option_field type.text;
  };
}
