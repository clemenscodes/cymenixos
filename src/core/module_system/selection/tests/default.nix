{ module_system }:
let
  inherit (module_system.selection) default_interface designated_interface;
  selectors = {
    fzf = {
      program = "fzf";
      default_selector = true;
    };
    television = {
      program = "tv";
      default_selector = false;
    };
  };
  editors = {
    zed = {
      command = "zeditor";
      default_selection = true;
    };
    neovim = {
      command = "nvim";
      default_selection = false;
    };
  };
  undecided_editors = editors // {
    zed = editors.zed // {
      default_selection = false;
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
  {
    name = "the interface whose named field states the designation is the designated one";
    outcome = designated_interface "default_selector" selectors;
    expectation = selectors.fzf;
  }
  {
    name = "an interface that states only another field is never the designated one";
    outcome = designated_interface "default_selection" selectors;
    expectation = null;
  }
  {
    name = "one adapter alone is the designated one without the field";
    outcome = designated_interface "default_selector" {
      inherit (selectors) television;
    };
    expectation = selectors.television;
  }
]
