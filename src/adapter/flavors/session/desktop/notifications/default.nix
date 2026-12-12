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
  inherit (structure) field;
  inherit (ports.flavors) appearance;
  inherit (cymenixos.desktop.structures) notifications notification_service;
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies = {
    theme = type.option (type.adapter appearance.theme);
    fonts.text = type.option (type.adapter appearance.fonts.text);
    panels = type.map (type.adapter ports.flavors.session.desktop.panel);
  };
  settings = structure "notifications settings" (
    notifications.fields
    // {
      appearance = field cymenixos.appearance.structures.exception {
        default = { };
      };
    }
  );
  interface = notification_service;
}
