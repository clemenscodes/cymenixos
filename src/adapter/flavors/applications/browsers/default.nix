{ cymenixos, ... }:
let
  inherit (cymenixos)
    cost
    port
    ports
    structure
    type
    ;
  inherit (structure) field;
  inherit (ports.flavors.appearance) theme;
in
port {
  adapter_cost = cost.activation;
  entry = "browser";
  markers = [ cymenixos.authority.account_marker ];
  collection = structure "browsers" {
    default_browser = field (type.option type.entry) { default = null; };
  };
  dependencies = {
    theme = type.option (type.adapter theme);
    region = type.option (type.adapter ports.flavors.region);
  };
  settings = structure "browser" {
    appearance = field cymenixos.appearance.structures.exception { default = { }; };
  };
  inherit (cymenixos.linux.structures.applications) interface;
}
