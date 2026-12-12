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
  targets = type.enumeration [
    "primary"
    "clipboard"
  ];
  selection = structure "viewer selection" {
    target = structure.field targets { default = "primary"; };
  };
in
port {
  adapters = cardinality.list;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies = {
    theme = type.option (type.adapter appearance.theme);
    fonts.monospace = type.option (type.adapter appearance.fonts.monospace);
    editors = type.map (type.adapter ports.flavors.applications.text.editors);
  };
  settings = structure "viewer" {
    default_viewer = structure.field (type.option type.selection) {
      default = null;
    };
    appearance = structure.field cymenixos.appearance.structures.exception {
      default = { };
    };
    selection = structure.field selection { default = { }; };
  };
  interface = cymenixos.linux.structures.applications.tool_interface;
}
