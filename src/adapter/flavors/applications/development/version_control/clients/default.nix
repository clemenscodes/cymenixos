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
  inherit (ports.flavors.applications.development) version_control;
in
port {
  adapters = cardinality.list;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies = {
    version_control = type.adapter version_control;
    theme = type.option (type.adapter ports.flavors.appearance.theme);
    region = type.option (type.adapter ports.flavors.region);
    fonts.monospace = type.option (
      type.adapter ports.flavors.appearance.fonts.monospace
    );
  };
  settings = structure "clients" {
    default_client = field (type.option type.selection) { default = null; };
    appearance = field cymenixos.appearance.structures.exception { default = { }; };
    region = field (type.option cymenixos.region.structures.exception) {
      default = { };
    };
  };
  interface = cymenixos.applications.structures.tool_interface;
}
