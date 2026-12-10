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
  inherit (cymenixos.appearance.structures) exception;
  inherit (ports.flavors) appearance;
in
port {
  adapters = cardinality.list;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies = {
    theme = type.option (type.adapter appearance.theme);
    fonts.monospace = type.option (type.adapter appearance.fonts.monospace);
  };
  settings = structure "terminal" {
    default_terminal = structure.field (type.option type.selection) {
      default = null;
    };
    appearance = structure.field exception { default = { }; };
  };
  interface = cymenixos.linux.structures.applications.tool_interface;
}
