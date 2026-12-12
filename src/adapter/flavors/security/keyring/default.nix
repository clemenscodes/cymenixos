{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    port
    structure
    type
    ;
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.machine_marker ];
  settings = structure "keyring" {
    services = structure.field (type.list type.text) { default = [ "login" ]; };
  };
  interface = structure "keyring interface" {
    protocol = structure.field (type.enumeration [ "secret_service" ]) { };
  };
}
