{ core, ports, ... }:
let
  inherit (core.module_system)
    cost
    port
    structure
    type
    ;
  inherit (ports.flavors) appearance session;
in
port {
  adapter_cost = cost.activation;
  entry = "toolkit";
  markers = [ core.authority.account_marker ];
  dependencies = {
    theme = type.option (type.adapter appearance.theme);
    cursor = type.option (type.adapter appearance.cursor);
    font = type.option (type.adapter appearance.fonts.text);
    desktop = type.option (type.adapter session.desktop);
  };
  settings = structure "toolkit" {
    appearance = structure.field core.appearance.structures.exception {
      default = { };
    };
  };
}
