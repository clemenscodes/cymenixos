{ core, ports, ... }:
let
  inherit (core.module_system)
    cost
    port
    structure
    type
    ;
  inherit (ports.flavors) appearance;
in
port {
  adapter_cost = cost.activation;
  markers = [ core.authority.account_marker ];
  dependencies = {
    theme = type.option (type.adapter appearance.theme);
    text_font = type.option (type.adapter appearance.fonts.text);
  };
  settings = structure "notifications" {
    appearance = structure.field core.appearance.structures.exception {
      default = { };
    };
  };
}
