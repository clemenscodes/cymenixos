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
  inherit (structure) field list_field option_field;
  inherit (cymenixos.process) structures;
  credential = structure "credential" {
    address = field type.text { };
    invocation = field structures.invocation { };
  };
in
port {
  adapters = cardinality.list;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies.theme = type.option (type.adapter ports.flavors.appearance.theme);
  settings = structure "forge" {
    appearance = field cymenixos.appearance.structures.exception { default = { }; };
    protocol = option_field (
      type.enumeration [
        "ssh"
        "https"
      ]
    );
  };
  interface = structure "forge interface" {
    credentials = list_field credential;
  };
}
