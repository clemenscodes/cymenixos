{ core, platform }:
let
  inherit (core.module_system)
    cost
    presence
    type
    ;
  port = platform.tree.ports.flavors.session.shell.selection;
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
    name = "the selection of the shell belongs to a user";
    outcome = port.markers;
    expectation = [ core.authority.account_marker ];
  }
  {
    name = "replacing the selection of the shell costs an activation";
    outcome = port.adapter_cost;
    expectation = cost.activation;
  }
  {
    name = "a flavor may leave the selection of the shell out";
    outcome = port.presence;
    expectation = presence.option;
  }
  {
    name = "the selection of the shell has no entries";
    outcome = port.entry;
    expectation = null;
  }
  {
    name = "the selection of the shell has no settings of its own";
    outcome = setting_errors { package = "starship"; };
    expectation = [ "field_excess" ];
  }
  {
    name = "the selection of the shell receives and offers nothing";
    outcome = {
      inherit (port) reception;
      inherit (port.interface) fields;
    };
    expectation = {
      reception = null;
      fields = { };
    };
  }
]
