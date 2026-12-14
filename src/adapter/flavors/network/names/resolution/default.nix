{ cymenixos, ... }:
let
  inherit (cymenixos)
    authority
    cardinality
    cost
    port
    structure
    type
    ;
  record = structure "resolution record" {
    addition = structure.field type.text { };
    removal = structure.field type.text { };
  };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ authority.machine_marker ];
  settings = structure "resolution" {
    nameservers = structure.list_field type.text;
  };
  interface = structure "resolution interface" {
    record = structure.field record { };
  };
}
