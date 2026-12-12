{ cymenixos, ... }:
let
  inherit (cymenixos)
    cost
    filling
    presence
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
    outcome = port.presence;
    expectation = presence.option;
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
    name = "a tool of selection of the shell receives nothing";
    outcome = port.reception;
    expectation = null;
  }
  {
    name = "a tool of selection offers its pickers of files and of lines";
    outcome = interface_errors {
      pickers = {
        files = "/bin/fzf-files";
        lines = "/bin/fzf-lines";
      };
    };
    expectation = [ ];
  }
  {
    name = "a tool of selection without its picker of lines misses a field";
    outcome = interface_errors { pickers.files = "/bin/fzf-files"; };
    expectation = [ "field_absence" ];
  }
]
