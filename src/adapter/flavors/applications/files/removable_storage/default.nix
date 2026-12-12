{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    port
    ports
    type
    ;
  inherit (ports.flavors.hardware.peripherals) removable_storage;
  inherit (ports.flavors.session) desktop;
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies = {
    removable_storage = type.adapter removable_storage;
    notifications = type.option (type.adapter desktop.notifications);
    panels = type.map (type.adapter desktop.panel);
    terminals = type.map (type.adapter ports.flavors.applications.terminal);
  };
}
