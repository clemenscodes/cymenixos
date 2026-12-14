{ cymenixos, ... }:
let
  inherit (cymenixos)
    type
    ;
  settings = import ../. { inherit cymenixos; };
  marker_name = marker: marker.name;
  errors =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = settings.settings;
        inherit value;
      }
    );
in
[
  {
    name = "the settings of a flavor are an option";
    outcome = settings.adapters.name;
    expectation = "optional";
  }
  {
    name = "a change of the settings needs an activation";
    outcome = settings.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the settings belong to the machine";
    outcome = map marker_name settings.markers;
    expectation = [ "authority.machine" ];
  }
  {
    name = "the settings need no setting of the port";
    outcome = errors { };
    expectation = [ ];
  }
  {
    name = "a setting of the port of the settings is unknown";
    outcome = errors { extra = 1; };
    expectation = [ "field_excess" ];
  }
]
