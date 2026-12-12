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
  inherit (cymenixos.linux.structures.applications) application;
  inherit (cymenixos.process.structures) invocation;
  inherit (cymenixos.appearance.structures) exception;
  inherit (ports.flavors) appearance;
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
  dependencies = {
    theme = type.option (type.adapter appearance.theme);
    fonts = {
      monospace = type.option (type.adapter appearance.fonts.monospace);
      text = type.option (type.adapter appearance.fonts.text);
    };
    region = type.option (type.adapter ports.flavors.region);
    keyboard = type.option (type.adapter ports.flavors.input.keyboard);
    selection = type.map (type.adapter ports.flavors.session.shell.selection);
  };
  settings = structure "editors" {
    default_editor = field (type.option type.selection) { default = null; };
    input = field cymenixos.input.structures.exception { default = { }; };
    appearance = field exception { default = { }; };
    region = field cymenixos.region.structures.exception { default = { }; };
  };
  interface = structure "editor interface" {
    application = field application { };
    surface = field surfaces { };
    comparison = field comparison { default = { }; };
    position = field (type.option position) { default = null; };
    default = field type.boolean { default = false; };
  };
}
