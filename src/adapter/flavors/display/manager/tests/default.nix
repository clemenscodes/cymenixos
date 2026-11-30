{ core }:
let
  inherit (core.module_system) type;
  manager = import ../. { inherit core; };
  marker_name = marker: marker.name;
  errors =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = manager.settings;
        inherit value;
      }
    );
in
[
  {
    name = "the manager of a flavor is an option";
    outcome = manager.presence.name;
    expectation = "option";
  }
  {
    name = "a change of the manager needs an activation";
    outcome = manager.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the manager belongs to the machine";
    outcome = map marker_name manager.markers;
    expectation = [ "authority.machine" ];
  }
  {
    name = "the manager needs no setting of the port";
    outcome = errors { };
    expectation = [ ];
  }
  {
    name = "a setting of the port of the manager is unknown";
    outcome = errors { extra = 1; };
    expectation = [ "field_excess" ];
  }
  {
    name = "the manager of the display has no entries";
    outcome = manager.entry;
    expectation = null;
  }
]
