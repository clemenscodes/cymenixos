{ cymenixos, ... }:
let
  inherit (cymenixos) type;
  thermal_management = import ../. { inherit cymenixos; };
  marker_names = map (marker: marker.name) thermal_management.markers;
  setting_variants =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = thermal_management.settings;
        inherit value;
      }
    );
in
[
  {
    name = "thermal management costs an activation to change";
    outcome = thermal_management.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "thermal management is an option a flavor may leave out";
    outcome = thermal_management.adapters.name;
    expectation = "optional";
  }
  {
    name = "thermal management belongs to the authority of the machine";
    outcome = marker_names;
    expectation = [ "authority.machine" ];
  }
  {
    name = "thermal management is one concept and has no entries";
    outcome = thermal_management.entry;
    expectation = null;
  }
  {
    name = "a setting that the port does not declare is refused";
    outcome = setting_variants { unknown = true; };
    expectation = [ "field_excess" ];
  }
]
