{ cymenixos, ... }:
let
  inherit (cymenixos) type;
  bluetooth = import ../. { inherit cymenixos; };
  marker_names = map (marker: marker.name) bluetooth.markers;
  error_places =
    value:
    map
      (settings_error: {
        inherit (settings_error) variant path;
      })
      (
        type.errors {
          type = bluetooth.settings;
          inherit value;
        }
      );
in
[
  {
    name = "bluetooth costs an activation to change";
    outcome = bluetooth.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "bluetooth is an option a flavor may leave out";
    outcome = bluetooth.presence.name;
    expectation = "option";
  }
  {
    name = "bluetooth belongs to the authority of the machine";
    outcome = marker_names;
    expectation = [ "authority.machine" ];
  }
  {
    name = "a controller that is dual, basic rate or low energy conforms";
    outcome = map (mode: error_places { controller = { inherit mode; }; }) [
      "dual_mode"
      "basic_rate"
      "low_energy"
    ];
    expectation = [
      [ ]
      [ ]
      [ ]
    ];
  }
  {
    name = "a connection beside normal and fast is refused";
    outcome = error_places { controller.connection = "slow_connection"; };
    expectation = [
      {
        variant = "type_mismatch";
        path = [
          "controller"
          "connection"
        ];
      }
    ];
  }
  {
    name = "a power state beside manual control and automation is refused";
    outcome = error_places { controller.power = "always_on"; };
    expectation = [
      {
        variant = "type_mismatch";
        path = [
          "controller"
          "power"
        ];
      }
    ];
  }
  {
    name = "a setting that the controller does not declare is refused";
    outcome = error_places { controller.discoverable = true; };
    expectation = [
      {
        variant = "field_excess";
        path = [
          "controller"
          "discoverable"
        ];
      }
    ];
  }
]
