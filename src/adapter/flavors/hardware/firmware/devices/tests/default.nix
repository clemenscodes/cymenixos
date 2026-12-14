{ cymenixos, ... }:
let
  inherit (cymenixos) type;
  firmware_devices = import ../. { inherit cymenixos; };
  marker_names = map (marker: marker.name) firmware_devices.markers;
  setting_variants =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = firmware_devices.settings;
        inherit value;
      }
    );
in
[
  {
    name = "firmware costs a reboot to change";
    outcome = firmware_devices.adapter_cost.name;
    expectation = "reboot";
  }
  {
    name = "firmware is an option a flavor may leave out";
    outcome = firmware_devices.adapters.name;
    expectation = "list";
  }
  {
    name = "firmware belongs to the authority of the machine";
    outcome = marker_names;
    expectation = [ "authority.machine" ];
  }
  {
    name = "firmware takes a list of adapters, side by side";
    outcome = firmware_devices.adapters.name;
    expectation = "list";
  }
  {
    name = "firmware is one concept and has no entries";
    outcome = firmware_devices.entry;
    expectation = null;
  }
  {
    name = "a setting that the port does not declare is refused";
    outcome = setting_variants { unknown = true; };
    expectation = [ "field_excess" ];
  }
]
