{ cymenixos, ... }:
let
  inherit (cymenixos) type;
  removable_storage = import ../. { inherit cymenixos; };
  marker_names = map (marker: marker.name) removable_storage.markers;
  setting_variants =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = removable_storage.settings;
        inherit value;
      }
    );
in
[
  {
    name = "removable storage costs an activation to change";
    outcome = removable_storage.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "removable storage is an option a flavor may leave out";
    outcome = removable_storage.adapters.name;
    expectation = "optional";
  }
  {
    name = "removable storage belongs to the authority of the machine";
    outcome = marker_names;
    expectation = [ "authority.machine" ];
  }
  {
    name = "removable storage is one concept and has no entries";
    outcome = removable_storage.entry;
    expectation = null;
  }
  {
    name = "a setting that the port does not declare is refused";
    outcome = setting_variants { unknown = true; };
    expectation = [ "field_excess" ];
  }
]
