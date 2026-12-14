{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    port
    ports
    structure
    type
    ;
  inherit (structure) field list_field;
  inherit (ports.flavors) appearance region;
  inherit (ports.flavors.applications.mail) accounts;
in
port {
  adapters = cardinality.list;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies = {
    accounts = type.collection accounts;
    theme = type.option (type.adapter appearance.theme);
    region = type.option (type.adapter region);
  };
  settings = structure "mail client" {
    default_client = field (type.option type.selection) { default = null; };
    appearance = field cymenixos.appearance.structures.exception {
      default = { };
    };
    region = field (type.option cymenixos.region.structures.exception) {
      default = { };
    };
  };
  interface = structure "mail client interface" (
    cymenixos.applications.structures.tool_interface.fields
    // {
      key_bindings = list_field cymenixos.desktop.structures.key_binding;
    }
  );
}
