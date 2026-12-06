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
  settings = structure "certificate authorities" {
    exclusions = structure.field (type.list type.text) {
      default = [ "Comodo AAA Services root" ];
    };
  };
}
