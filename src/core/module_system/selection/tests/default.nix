{ module_system }:
let
  inherit (module_system.selection) default_interface;
  editors = {
    zed = {
      command = "zeditor";
      default = true;
    };
    neovim = {
      command = "nvim";
      default = false;
    };
  };
  undecided_editors = editors // {
    zed = editors.zed // {
      default = false;
    };
  };
in
[
  {
    name = "the interface that states itself the default is the default";
    outcome = default_interface editors;
    expectation = editors.zed;
  }
  {
    name = "several adapters without a default yield none";
    outcome = default_interface undecided_editors;
    expectation = null;
  }
  {
    name = "one adapter alone is the default without a setting";
    outcome = default_interface { inherit (undecided_editors) neovim; };
    expectation = editors.neovim;
  }
  {
    name = "a port that selects no adapter yields no interface";
    outcome = default_interface { };
    expectation = null;
  }
  {
    name = "an interface without the field default is never the default";
    outcome = default_interface {
      discord.command = "discord";
      element.command = "element";
    };
    expectation = null;
  }
]
