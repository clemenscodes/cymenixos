{ cymenixos, ... }:
let
  inherit (cymenixos)
    cost
    port
    ports
    structure
    type
    ;
in
port {
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies.theme = type.option (type.adapter ports.flavors.appearance.theme);
  settings = structure "viewer" {
    appearance = structure.field cymenixos.appearance.structures.exception {
      default = { };
    };
  };
  inherit (cymenixos.linux.structures.applications) interface;
}
