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
  inherit (structure) field option_field;
  inherit (cymenixos.appearance.structures) exception;
  inherit (ports.flavors.applications.files) directories;
  visibilities = type.enumeration [
    "display"
    "concealment"
  ];
  deletions = type.enumeration [
    "trash"
    "erasure"
  ];
  listing = structure "manager listing" {
    hidden_files = field visibilities { default = "concealment"; };
    link_targets = field visibilities { default = "display"; };
  };
  shell = structure "manager shell" {
    binding = option_field type.text;
  };
in
port {
  adapters = cardinality.list;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies = {
    theme = type.option (type.adapter ports.flavors.appearance.theme);
    directories = type.option (type.adapter directories);
  };
  settings = structure "manager" {
    default_manager = field (type.option type.selection) { default = null; };
    appearance = field exception { default = { }; };
    shortcuts = field (type.map type.text) { default = { }; };
    listing = field listing { default = { }; };
    deletion = field deletions { default = "trash"; };
    shell = field shell { default = { }; };
  };
  interface = cymenixos.linux.structures.applications.tool_interface;
}
