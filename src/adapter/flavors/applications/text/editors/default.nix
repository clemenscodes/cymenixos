{
  core,
  platform,
  ports,
  ...
}:
let
  inherit (core.module_system)
    cost
    port
    structure
    type
    ;
  inherit (structure) field;
  inherit (platform.structures.applications) application;
  inherit (core.process.structures) invocation;
  inherit (core.appearance.structures) exception;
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
  comparison = structure "editor comparison" {
    difference = field (type.option difference) { default = null; };
    merge = field (type.option merge) { default = null; };
  };
in
port {
  adapter_cost = cost.activation;
  entry = "editor";
  markers = [ core.authority.account_marker ];
  dependencies = {
    theme = type.option (type.adapter appearance.theme);
    monospace = type.option (type.adapter appearance.fonts.monospace);
    text = type.option (type.adapter appearance.fonts.text);
  };
  settings = structure "editor" {
    appearance = field exception { default = { }; };
  };
  collection = structure "editors" {
    default_editor = field (type.option type.entry) { default = null; };
  };
  interface = structure "editor interface" {
    application = field application { };
    surface = field surfaces { };
    comparison = field comparison { default = { }; };
  };
}
