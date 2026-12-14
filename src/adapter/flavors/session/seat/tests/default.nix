{ cymenixos, ... }:
let
  inherit (cymenixos)
    type
    ;
  seat = import ../. { inherit cymenixos; };
  marker_name = marker: marker.name;
  errors =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = seat.settings;
        inherit value;
      }
    );
in
[
  {
    name = "the seat of a flavor is an option";
    outcome = seat.adapters.name;
    expectation = "optional";
  }
  {
    name = "a change of the seat needs a reboot";
    outcome = seat.adapter_cost.name;
    expectation = "reboot";
  }
  {
    name = "the seat belongs to the machine";
    outcome = map marker_name seat.markers;
    expectation = [ "authority.machine" ];
  }
  {
    name = "the seat depends on the login of its flavor, which may be absent";
    outcome = {
      inherit (seat.dependencies.login) variant;
      port = seat.dependencies.login.element.port.key;
    };
    expectation = {
      variant = "option";
      port = "flavors.(flavor).session.login";
    };
  }
  {
    name = "the seat needs no setting of the port";
    outcome = errors { };
    expectation = [ ];
  }
  {
    name = "a setting of the port of the seat is unknown";
    outcome = errors { extra = 1; };
    expectation = [ "field_excess" ];
  }
]
