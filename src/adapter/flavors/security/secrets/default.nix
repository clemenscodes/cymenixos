{ cymenixos, ... }:
let
  inherit (cymenixos)
    cost
    port
    structure
    type
    ;
in
port {
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.machine_marker ];
  settings = structure "secrets" {
    files = structure.field (type.list cymenixos.linux.structures.secrets.secret) {
      default = [ ];
    };
  };
}
