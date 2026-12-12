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
  inherit (ports.flavors.appearance) fonts theme;
in
port {
  adapters = cardinality.list;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies = {
    theme = type.option (type.adapter theme);
    fonts = {
      text = type.option (type.adapter fonts.text);
      monospace = type.option (type.adapter fonts.monospace);
      serif = type.option (type.adapter fonts.serif);
    };
    region = type.option (type.adapter ports.flavors.region);
  };
  settings = structure "browsers" {
    default_browser = field (type.option type.selection) { default = null; };
    appearance = field cymenixos.appearance.structures.exception { default = { }; };
    region = field cymenixos.region.structures.exception { default = { }; };
  };
  interface = cymenixos.linux.structures.applications.tool_interface;
}
