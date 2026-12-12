{ cymenixos, ... }:
let
  inherit (cymenixos)
    authority
    cardinality
    cost
    port
    structure
    type
    ;
  inherit (cymenixos.ports.flavors) appearance session;
in
port {
  adapters = cardinality.multiple "toolkit";
  adapter_cost = cost.activation;
  markers = [ authority.account_marker ];
  dependencies = {
    theme = type.option (type.adapter appearance.theme);
    cursor = type.option (type.adapter appearance.cursor);
    icons = type.option (type.adapter appearance.icons);
    fonts = {
      text = type.option (type.adapter appearance.fonts.text);
      monospace = type.option (type.adapter appearance.fonts.monospace);
    };
    desktop = type.option (type.adapter session.desktop);
  };
  settings = structure "toolkit" {
    appearance = structure.field cymenixos.appearance.structures.exception {
      default = { };
    };
  };
}
