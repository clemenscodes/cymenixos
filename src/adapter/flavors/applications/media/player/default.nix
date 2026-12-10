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
  inherit (cymenixos.appearance.structures) exception;
  inherit (ports.flavors.appearance) theme;
in
port {
  adapters = cardinality.list;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies = {
    theme = type.option (type.adapter theme);
  };
  settings = structure "player" {
    default_player = field (type.option type.selection) { default = null; };
    appearance = field exception { default = { }; };
  };
  interface = cymenixos.linux.structures.applications.tool_interface;
}
