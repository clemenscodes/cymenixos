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
  inherit (ports.flavors.appearance) theme;
  inherit (ports.flavors.applications.mail) accounts;
in
port {
  adapters = cardinality.multiple "client";
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies = {
    accounts = type.collection accounts;
    theme = type.option (type.adapter theme);
  };
  settings = structure "mail client" {
    appearance = field cymenixos.appearance.structures.exception { default = { }; };
  };
}
