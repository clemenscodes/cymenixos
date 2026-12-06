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
  adapters = cardinality.multiple "client";
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  collection = structure "clients" {
    default_client = field (type.option type.entry) { default = null; };
  };
  dependencies = {
    version_control = type.adapter version_control;
    theme = type.option (type.adapter ports.flavors.appearance.theme);
  };
  settings = structure "client" {
    appearance = field cymenixos.appearance.structures.exception { default = { }; };
  };
  inherit (cymenixos.linux.structures.applications) interface;
}
