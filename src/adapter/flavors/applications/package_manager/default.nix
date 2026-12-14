{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    port
    structure
    type
    ;
  inherit (structure) field list_field;
  collection = structure "package manager collection" {
    name = field type.text { };
    path = field type.text { };
  };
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
  interface = structure "package manager interface" (
    cymenixos.applications.structures.tool_interface.fields
    // {
      collections = list_field collection;
    }
  );
}
