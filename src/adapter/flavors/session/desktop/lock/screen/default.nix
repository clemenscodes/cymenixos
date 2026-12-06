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
  inherit (ports.flavors.applications.files) directories;
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies = {
    theme = type.option (type.adapter theme);
    directories = type.option (type.adapter directories);
  };
  settings = structure "lock screen" {
    appearance = field cymenixos.appearance.structures.exception { default = { }; };
  };
  interface = structure "lock screen interface" {
    command = field type.text { };
  };
}
