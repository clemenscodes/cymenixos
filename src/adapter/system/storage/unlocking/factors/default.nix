{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    port
    structure
    type
    ;
  key = structure "factor key" {
    origin = structure.field (type.enumeration [
      "console"
      "file"
      "card"
      "firmware"
    ]) { };
    path = structure.field (type.option type.text) { default = null; };
    source = structure.field (type.option type.text) { default = null; };
    relying_party = structure.field (type.option type.text) { default = null; };
    salt = structure.field (type.option type.text) { default = null; };
    card_fingerprints = structure.field (type.map type.text) { default = { }; };
    modules = structure.list_field type.text;
  };
in
port {
  adapters = cardinality.multiple "factor";
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.machine_marker ];
  interface = structure "factor interface" {
    key = structure.field key { };
  };
}
