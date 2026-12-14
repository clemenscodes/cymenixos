{ cymenixos, ... }:
let
  inherit (cymenixos) type;
  scanning = import ../. { inherit cymenixos; };
  marker_names = map (marker: marker.name) scanning.markers;
  setting_variants =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = scanning.settings;
        inherit value;
      }
    );
in
[
  {
    name = "scanning costs an activation to change";
    outcome = scanning.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "scanning is an option a flavor may leave out";
    outcome = scanning.adapters.name;
    expectation = "optional";
  }
  {
    name = "scanning belongs to the authority of the machine";
    outcome = marker_names;
    expectation = [ "authority.machine" ];
  }
  {
    name = "scanning is one concept and has no entries";
    outcome = scanning.entry;
    expectation = null;
  }
  {
    name = "a setting that the port does not declare is refused";
    outcome = setting_variants { unknown = true; };
    expectation = [ "field_excess" ];
  }
]
