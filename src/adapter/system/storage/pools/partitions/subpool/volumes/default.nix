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
  growth = structure "volume growth" {
    reserve = field type.text { };
    step = field type.text { };
    limit = field type.text { };
  };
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
    growth = field (type.option growth) {
      default = null;
      cost = cost.activation;
    };
  };
}
