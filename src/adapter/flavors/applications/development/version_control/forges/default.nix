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
  inherit (structure) field list_field;
  inherit (cymenixos.process) structures;
  credential = structure "credential" {
    address = field type.text { };
    invocation = field structures.invocation { };
  };
in
port {
  adapters = cardinality.multiple "forge";
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies.theme = type.option (type.adapter ports.flavors.appearance.theme);
  settings = structure "forge" {
    appearance = field cymenixos.appearance.structures.exception { default = { }; };
  };
  interface = structure "forge interface" {
    credentials = list_field credential;
  };
}
