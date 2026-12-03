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
  inherit (cymenixos.appearance.structures) exception;
  inherit (ports.flavors.appearance) theme;
in
port {
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies = {
    theme = type.option (type.adapter theme);
  };
  settings = structure "player" {
    appearance = field exception { default = { }; };
  };
  inherit (cymenixos.linux.structures.applications) interface;
}
