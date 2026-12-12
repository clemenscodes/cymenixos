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
in
port {
  adapters = cardinality.list;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies.theme = type.option (type.adapter ports.flavors.appearance.theme);
  settings = structure "editors" {
    default_editor = structure.field (type.option type.selection) {
      default = null;
    };
    appearance = structure.field cymenixos.appearance.structures.exception {
      default = { };
    };
  };
  interface = cymenixos.linux.structures.applications.tool_interface;
}
