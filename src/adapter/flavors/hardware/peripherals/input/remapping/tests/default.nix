{ cymenixos, ... }:
let
  inherit (cymenixos) filling type;
  remapping = import ../. { inherit cymenixos; };
  marker_names = map (marker: marker.name) remapping.markers;
  modifier_map = {
    name = "CapsLock to Control and Escape";
    key = "CAPSLOCK";
    modifier.key = "CONTROL_L";
    tap.key = "ESC";
  };
  error_locations =
    value:
    map
      (settings_error: {
        inherit (settings_error) variant path;
      })
      (
        type.errors {
          type = remapping.settings;
          inherit value;
        }
      );
  without_modifier_maps = filling {
    type = remapping.settings;
    value = { };
  };
in
[
  {
    name = "remapping costs an activation to change";
    outcome = remapping.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "remapping is an option a flavor may leave out";
    outcome = remapping.adapters.name;
    expectation = "optional";
  }
  {
    name = "remapping belongs to the authority of the machine";
    outcome = marker_names;
    expectation = [ "authority.machine" ];
  }
  {
    name = "remapping states no modifier map by default";
    outcome = without_modifier_maps.modifier_maps;
    expectation = [ ];
  }
  {
    name = "a modifier map with all its keys conforms";
    outcome = error_locations { modifier_maps = [ modifier_map ]; };
    expectation = [ ];
  }
  {
    name = "a modifier map without its tap misses a field";
    outcome = error_locations {
      modifier_maps = [ (removeAttrs modifier_map [ "tap" ]) ];
    };
    expectation = [
      {
        variant = "field_absence";
        path = [
          "modifier_maps"
          0
          "tap"
        ];
      }
    ];
  }
  {
    name = "a timeout of a tap that is a text is refused";
    outcome = error_locations {
      modifier_maps = [
        (
          modifier_map
          // {
            tap = modifier_map.tap // {
              timeout_milliseconds = "fast";
            };
          }
        )
      ];
    };
    expectation = [
      {
        variant = "type_mismatch";
        path = [
          "modifier_maps"
          0
          "tap"
          "timeout_milliseconds"
        ];
      }
    ];
  }
  {
    name = "a modifier map that is no list is refused";
    outcome = error_locations { modifier_maps = modifier_map; };
    expectation = [
      {
        variant = "type_mismatch";
        path = [ "modifier_maps" ];
      }
    ];
  }
]
