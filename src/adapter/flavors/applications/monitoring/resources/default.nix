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
in
port {
  adapters = cardinality.list;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies = {
    theme = type.option (type.adapter ports.flavors.appearance.theme);
    keyboard = type.option (type.adapter ports.flavors.input.keyboard);
  };
  settings = structure "resources" {
    default_monitor = field (type.option type.selection) { default = null; };
    appearance = field cymenixos.appearance.structures.exception { default = { }; };
    input = field cymenixos.input.structures.exception { default = { }; };
  };
  interface = cymenixos.linux.structures.applications.tool_interface;
}
