{ cymenixos, ... }:
let
  inherit (cymenixos)
    cost
    filling
    type
    ;
  port = cymenixos.tree.ports.flavors.session.shell.selection;
  type_errors =
    structure_type: value:
    map (stated_error: stated_error.variant) (
      type.errors {
        type = structure_type;
        inherit value;
      }
    );
  setting_errors = type_errors port.settings;
  interface_errors = type_errors port.interface;
in
[
  {
    name = "a tool of selection of the shell belongs to a user";
    outcome = port.markers;
    expectation = [ cymenixos.authority.account_marker ];
  }
  {
    name = "replacing a tool of selection of the shell costs an activation";
    outcome = port.adapter_cost;
    expectation = cost.activation;
  }
  {
    name = "a flavor may leave the tools of selection of the shell out";
    outcome = port.adapters.name;
    expectation = "list";
  }
  {
    name = "a flavor selects its tools of selection side by side as a list of adapters";
    outcome = {
      cardinality = port.adapters.name;
      inherit (port) entry;
    };
    expectation = {
      cardinality = "list";
      entry = null;
    };
  }
  {
    name = "a tool of selection of the shell has no settings of its own";
    outcome = setting_errors { package = "starship"; };
    expectation = [ "field_excess" ];
  }
  {
    name = "a flavor names no default tool of selection by default";
    outcome =
      (filling {
        type = port.settings;
        value = { };
      }).default_selector;
    expectation = null;
  }
  {
    name = "a tool of selection offers its pickers of files and of lines and its program";
    outcome = interface_errors {
      pickers = {
        files = "/bin/fzf-files";
        lines = "/bin/fzf-lines";
      };
      program = "/bin/fzf";
    };
    expectation = [ ];
  }
  {
    name = "a tool of selection without a way to list lines offers no picker of lines";
    outcome = interface_errors {
      pickers.files = "/bin/fzf-files";
      program = "/bin/fzf";
    };
    expectation = [ ];
  }
  {
    name = "a tool of selection without its picker of files misses a field";
    outcome = interface_errors {
      pickers.lines = "/bin/fzf-lines";
      program = "/bin/fzf";
    };
    expectation = [ "field_absence" ];
  }
  {
    name = "a tool of selection without its program misses a field";
    outcome = interface_errors {
      pickers = {
        files = "/bin/fzf-files";
        lines = "/bin/fzf-lines";
      };
    };
    expectation = [ "field_absence" ];
  }
  {
    name = "a tool of selection states whether it is the default selector";
    outcome = interface_errors {
      pickers = {
        files = "/bin/fzf-files";
        lines = "/bin/fzf-lines";
      };
      program = "/bin/fzf";
      default_selector = true;
    };
    expectation = [ ];
  }
  {
    name = "the bare adjective default is no field of a tool of selection";
    outcome = interface_errors {
      pickers = {
        files = "/bin/fzf-files";
        lines = "/bin/fzf-lines";
      };
      program = "/bin/fzf";
      default = true;
    };
    expectation = [ "field_excess" ];
  }
]
