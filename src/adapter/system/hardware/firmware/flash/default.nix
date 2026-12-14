{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    port
    structure
    type
    ;
  inherit (structure) field list_field;
  signature = structure "flash signature" {
    public_keys = list_field type.text;
    signer = field (type.option type.text) { default = null; };
  };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.machine_marker ];
  settings = structure "flash" {
    signature = field signature { default = { }; };
  };
  interface = structure "flash interface" {
    writer = field type.derivation { };
  };
}
