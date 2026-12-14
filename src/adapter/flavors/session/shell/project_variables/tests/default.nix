{ cymenixos, ... }:
let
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
    name = "the loading of project variables belongs to a user";
    outcome = port.markers;
    expectation = [ cymenixos.authority.account_marker ];
  }
  {
    name = "replacing the loading of project variables costs an activation";
    outcome = port.adapter_cost;
    expectation = cost.activation;
  }
  {
    name = "a flavor may leave the loading of project variables out";
    outcome = port.adapters.name;
    expectation = "optional";
  }
  {
    name = "the loading of project variables has no entries";
    outcome = port.entry;
    expectation = null;
  }
  {
    name = "the loading of project variables has no settings of its own";
    outcome = setting_errors { package = "starship"; };
    expectation = [ "field_excess" ];
  }
  {
    name = "the loading of project variables offers nothing";
    outcome = port.interface.fields;
    expectation = { };
  }
]
