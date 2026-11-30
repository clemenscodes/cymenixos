{ module_system }:
let
  inherit (module_system.collection) default_interface;
  editors = {
    settings.default_editor = "zed";
    interfaces.zed.command = "zeditor";
  };
in
[
  {
    name = "the default entry of a collection yields its interface";
    outcome = default_interface editors "default_editor";
    expectation.command = "zeditor";
  }
  {
    name = "a collection that names no default entry yields none";
    outcome = default_interface (
      editors // { settings.default_editor = null; }
    ) "default_editor";
    expectation = null;
  }
  {
    name = "an absent collection yields no interface";
    outcome = default_interface null "default_editor";
    expectation = null;
  }
]
