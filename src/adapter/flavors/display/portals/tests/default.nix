{ cymenixos, ... }:
let
  inherit (cymenixos)
    type
    ;
  portals = import ../. { inherit cymenixos; };
  marker_name = marker: marker.name;
  errors =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = portals.settings;
        inherit value;
      }
    );
in
[
  {
    name = "the portals of a flavor are an option";
    outcome = portals.presence.name;
    expectation = "option";
  }
  {
    name = "a change of the portals needs an activation";
    outcome = portals.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the portals belong to the machine";
    outcome = map marker_name portals.markers;
    expectation = [ "authority.machine" ];
  }
  {
    name = "the portals need no setting of the port";
    outcome = errors { };
    expectation = [ ];
  }
  {
    name = "a setting of the port of the portals is unknown";
    outcome = errors { extra = 1; };
    expectation = [ "field_excess" ];
  }
]
