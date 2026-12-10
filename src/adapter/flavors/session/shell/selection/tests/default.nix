{ cymenixos, ... }:
let
  inherit (cymenixos)
    cost
    presence
    type
    ;
  port = cymenixos.tree.ports.flavors.session.shell.selection;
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
    name = "a tool of selection of the shell receives and offers nothing";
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
