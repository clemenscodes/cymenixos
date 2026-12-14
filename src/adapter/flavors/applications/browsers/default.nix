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
    region = type.option (type.adapter ports.flavors.region);
  };
  settings = structure "browsers" {
    default_browser = field (type.option type.selection) { default = null; };
    appearance = field cymenixos.appearance.structures.exception { default = { }; };
    region = field (type.option cymenixos.region.structures.exception) {
      default = { };
    };
  };
  interface = cymenixos.applications.structures.tool_interface;
}
