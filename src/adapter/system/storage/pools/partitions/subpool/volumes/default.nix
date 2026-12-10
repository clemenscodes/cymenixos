{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    port
    structure
    type
    ;
  inherit (structure) field;
  inherit (cymenixos.storage.structures) encryption growth;
in
port {
  adapters = cardinality.multiple "volume";
  adapter_cost = cost.installation;
  markers = [ cymenixos.authority.machine_marker ];
  settings = structure "volume" {
    size = field (type.option type.text) {
      default = null;
      cost = cost.installation;
    };
    encryption = field encryption {
      default = "plaintext";
      cost = cost.installation;
    };
    growth = field (type.option growth) {
      default = null;
      cost = cost.activation;
    };
  };
}
