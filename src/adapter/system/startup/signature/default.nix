{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    port
    structure
    type
    ;
  signer = structure "signature signer" {
    key = structure.field type.text { };
    certificate = structure.field type.text { };
    engine = structure.field (type.option type.text) { default = null; };
  };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.installation;
  markers = [ cymenixos.authority.machine_marker ];
  interface = structure "signature interface" {
    image = structure.field (type.option type.text) { default = null; };
    certificates = structure.list_field type.text;
    digests = structure.list_field type.text;
    exchange_keys = structure.list_field type.text;
    platform_key = structure.field (type.option type.text) { default = null; };
    signer = structure.field (type.option signer) { default = null; };
  };
}
