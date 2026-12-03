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
  inherit (ports.flavors.applications.mail) accounts;
in
port {
  adapter_cost = cost.activation;
  entry = "client";
  markers = [ cymenixos.authority.account_marker ];
  dependencies = {
    accounts = type.collection accounts;
    theme = type.option (type.adapter theme);
  };
  settings = structure "mail client" {
    appearance = field cymenixos.appearance.structures.exception { default = { }; };
  };
}
