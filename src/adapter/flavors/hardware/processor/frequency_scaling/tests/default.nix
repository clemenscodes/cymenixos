{ cymenixos, ... }:
let
  inherit (cymenixos) type;
  frequency_scaling = import ../. { inherit cymenixos; };
  marker_names = map (marker: marker.name) frequency_scaling.markers;
  setting_variants =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = frequency_scaling.settings;
        inherit value;
      }
    );
in
[
  {
    name = "frequency scaling costs an activation to change";
    outcome = frequency_scaling.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "frequency scaling is an option a flavor may leave out";
    outcome = frequency_scaling.adapters.name;
    expectation = "optional";
  }
  {
    name = "frequency scaling belongs to the authority of the machine";
    outcome = marker_names;
    expectation = [ "authority.machine" ];
  }
  {
    name = "frequency scaling is one concept and has no entries";
    outcome = frequency_scaling.entry;
    expectation = null;
  }
  {
    name = "a setting that the port does not declare is refused";
    outcome = setting_variants { unknown = true; };
    expectation = [ "field_excess" ];
  }
]
