{ cymenixos, ... }:
let
  inherit (builtins) attrNames;
  inherit (cymenixos)
    cost
    type
    ;
  port = import ../. { inherit cymenixos; };
  setting_errors =
    value:
    map (stated_error: stated_error.variant) (
      type.errors {
        type = port.settings;
        inherit value;
      }
    );
in
[
  {
    name = "a tool of navigation of the shell belongs to a user";
    outcome = port.markers;
    expectation = [ cymenixos.authority.account_marker ];
  }
  {
    name = "replacing a tool of navigation of the shell costs an activation";
    outcome = port.adapter_cost;
    expectation = cost.activation;
  }
  {
    name = "a flavor may leave the tools of navigation of the shell out";
    outcome = port.adapters.name;
    expectation = "list";
  }
  {
    name = "a flavor selects its tools of navigation side by side as a list of adapters";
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
    name = "a tool of navigation of the shell has no settings of its own";
    outcome = setting_errors { package = "starship"; };
    expectation = [ "field_excess" ];
  }
  {
    name = "a tool of navigation of the shell offers its program";
    outcome = attrNames port.interface.fields;
    expectation = [ "program" ];
  }
]
