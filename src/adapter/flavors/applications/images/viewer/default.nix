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
  adapters = cardinality.list;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  settings = structure "viewers" {
    default_viewer = structure.field (type.option type.selection) {
      default = null;
    };
  };
  interface = cymenixos.linux.structures.applications.tool_interface;
}
