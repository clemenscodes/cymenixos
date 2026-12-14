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
  inherit (cymenixos.applications.structures) application;
  inherit (cymenixos.process.structures) invocation;
  inherit (cymenixos.appearance.structures) exception;
  surfaces = type.enumeration [
    "terminal"
    "window"
  ];
  difference_files = type.enumeration [
    "original"
    "revision"
  ];
  merge_files = type.enumeration [
    "current_version"
    "incoming_version"
    "base"
    "result"
  ];
  difference = structure "editor difference" {
    invocation = field invocation { };
    files = field (type.list difference_files) { };
  };
  merge = structure "editor merge" {
    invocation = field invocation { };
    files = field (type.list merge_files) { };
  };
  position = structure "editor position" {
    invocation = field invocation { };
  };
  comparison = structure "editor comparison" {
    difference = field (type.option difference) { default = null; };
    merge = field (type.option merge) { default = null; };
  };
in
port {
  adapters = cardinality.list;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies.theme = type.option (type.adapter ports.flavors.appearance.theme);
  settings = structure "editors" {
    default_editor = field (type.option type.selection) { default = null; };
    appearance = field exception { default = { }; };
  };
  interface = structure "editor interface" {
    application = field application { };
    inherit (cymenixos.applications.structures) aliases;
    surface = field surfaces { };
    comparison = field comparison { default = { }; };
    position = field (type.option position) { default = null; };
    default_selection = field type.boolean { default = false; };
  };
}
