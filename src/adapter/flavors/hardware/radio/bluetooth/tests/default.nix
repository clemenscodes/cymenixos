{ cymenixos, ... }:
let
  inherit (cymenixos) type;
  bluetooth = import ../. { inherit cymenixos; };
  marker_names = map (marker: marker.name) bluetooth.markers;
  error_locations =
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
    outcome = bluetooth.adapters.name;
    expectation = "optional";
  }
  {
    name = "bluetooth belongs to the authority of the machine";
    outcome = marker_names;
    expectation = [ "authority.machine" ];
  }
  {
    name = "a controller that is dual, basic rate or low energy conforms";
    outcome = map (mode: error_locations { controller = { inherit mode; }; }) [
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
    name = "a fast connection that is no boolean is refused";
    outcome = error_locations { controller.fast_connection = "fast"; };
    expectation = [
      {
        variant = "type_mismatch";
        path = [
          "controller"
          "fast_connection"
        ];
      }
    ];
  }
  {
    name = "an automatic power that is no boolean is refused";
    outcome = error_locations { controller.automatic_power = "always_on"; };
    expectation = [
      {
        variant = "type_mismatch";
        path = [
          "controller"
          "automatic_power"
        ];
      }
    ];
  }
  {
    name = "a setting that the controller does not declare is refused";
    outcome = error_locations { controller.discoverable = true; };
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
