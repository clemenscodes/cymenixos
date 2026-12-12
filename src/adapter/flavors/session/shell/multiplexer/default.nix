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
  attachments = type.enumeration [
    "manual_attachment"
    "automatic_attachment"
  ];
  label = structure "label" {
    name = field type.text { };
    agent = field type.text { };
    program = field type.text { };
  };
in
port {
  adapters = cardinality.list;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies.theme = type.option (type.adapter ports.flavors.appearance.theme);
  settings = structure "multiplexer" {
    attachment = field attachments { default = "manual_attachment"; };
    appearance = field cymenixos.appearance.structures.exception { default = { }; };
  };
  reception.structure = structure "multiplexer work" {
    labels = list_field label;
  };
}
