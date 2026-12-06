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
  settings = structure "secrets" {
    files = structure.field (type.list cymenixos.linux.structures.secrets.secret) {
      default = [ ];
    };
  };
}
