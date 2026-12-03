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
  settings = structure "certificate authorities" {
    exclusions = structure.field (type.list type.text) {
      default = [ "Comodo AAA Services root" ];
    };
  };
}
