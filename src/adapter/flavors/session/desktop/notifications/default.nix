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
  inherit (ports.flavors) appearance;
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies = {
    theme = type.option (type.adapter appearance.theme);
    fonts.text = type.option (type.adapter appearance.fonts.text);
    panel = type.option (type.adapter ports.flavors.session.desktop.panel);
  };
  settings = structure "notifications" {
    appearance = structure.field cymenixos.appearance.structures.exception {
      default = { };
    };
  };
}
