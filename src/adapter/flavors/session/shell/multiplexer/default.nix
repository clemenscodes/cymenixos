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
in
port {
  adapters = cardinality.list;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies = {
    theme = type.option (type.adapter ports.flavors.appearance.theme);
    assistants = type.map (
      type.adapter ports.flavors.applications.development.assistants
    );
  };
  settings = structure "multiplexer" {
    automatic_attachment = field type.boolean { default = false; };
    appearance = field cymenixos.appearance.structures.exception { default = { }; };
  };
  interface = structure "multiplexer interface" {
    inherit (cymenixos.applications.structures) aliases;
  };
}
