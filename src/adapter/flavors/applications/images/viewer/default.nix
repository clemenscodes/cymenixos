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
in
port {
  adapters = cardinality.list;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies = {
    theme = type.option (type.adapter appearance.theme);
    fonts.text = type.option (type.adapter appearance.fonts.text);
    keyboard = type.option (type.adapter ports.flavors.input.keyboard);
  };
  settings = structure "viewers" {
    default_viewer = structure.field (type.option type.selection) {
      default = null;
    };
    input = field cymenixos.input.structures.exception { default = { }; };
    appearance = field cymenixos.appearance.structures.exception { default = { }; };
  };
  interface = cymenixos.linux.structures.applications.tool_interface;
}
