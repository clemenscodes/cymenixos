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
  settings = structure "package managers" {
    default_package_manager = structure.field (type.option type.selection) {
      default = null;
    };
  };
  interface = cymenixos.linux.structures.applications.tool_interface;
}
