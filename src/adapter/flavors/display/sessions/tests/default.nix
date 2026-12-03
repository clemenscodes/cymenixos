{ cymenixos, ... }:
let
  inherit (cymenixos)
    type
    ;
  sessions = import ../. { inherit cymenixos; };
  marker_name = marker: marker.name;
  errors =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = sessions.settings;
        inherit value;
      }
    );
in
[
  {
    name = "the sessions of a flavor are an option";
    outcome = sessions.presence.name;
    expectation = "option";
  }
  {
    name = "a change of the sessions needs an activation";
    outcome = sessions.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the sessions belong to the machine";
    outcome = map marker_name sessions.markers;
    expectation = [ "authority.machine" ];
  }
  {
    name = "the sessions need no setting of the port";
    outcome = errors { };
    expectation = [ ];
  }
  {
    name = "a setting of the port of the sessions is unknown";
    outcome = errors { extra = 1; };
    expectation = [ "field_excess" ];
  }
  {
    name = "every session is an entry named by its session";
    outcome = sessions.entry;
    expectation = "session";
  }
]
