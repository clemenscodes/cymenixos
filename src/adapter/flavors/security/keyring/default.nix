{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    port
    structure
    type
    ;
  inherit (cymenixos.security.structures.authentication) purpose;
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.machine_marker ];
  settings = structure "keyring" {
    purposes = structure.field (type.list purpose) {
      default = [ "console_login" ];
    };
  };
}
