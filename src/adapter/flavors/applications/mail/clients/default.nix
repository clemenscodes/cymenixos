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
  inherit (structure) field;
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
    fonts = {
      text = type.option (type.adapter appearance.fonts.text);
      monospace = type.option (type.adapter appearance.fonts.monospace);
    };
    region = type.option (type.adapter region);
  };
  settings = structure "mail client" {
    default_client = field (type.option type.selection) { default = null; };
    appearance = field cymenixos.appearance.structures.exception {
      default = { };
    };
    region = field cymenixos.region.structures.exception { default = { }; };
  };
  interface = cymenixos.linux.structures.applications.tool_interface;
}
