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
  public_key = structure "public key" {
    file = field type.text { };
    fingerprint = field type.text { };
  };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  settings = structure "agent" {
    trusted_keys = list_field public_key;
  };
  interface = structure "agent interface" {
    signing_program = field type.text { };
  };
}
