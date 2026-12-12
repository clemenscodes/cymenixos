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
  inherit (cymenixos.process.structures) duration;
  confirmation = structure "elevation confirmation" {
    retention = field (type.option duration) { default = null; };
    attempts = field (type.option type.integer) { default = null; };
  };
in
port {
  adapters = cardinality.list;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.machine_marker ];
  settings = structure "privilege elevation" {
    confirmation = field confirmation { default = { }; };
    search_directories = field (type.option (type.list type.text)) {
      default = null;
    };
  };
}
