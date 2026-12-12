{ cymenixos, ... }:
let
  inherit (builtins) attrNames;
  inherit (cymenixos) filling type;
  battery = import ../. { inherit cymenixos; };
  marker_names = map (marker: marker.name) battery.markers;
  setting_variants =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = battery.settings;
        inherit value;
      }
    );
  settings = filling {
    type = battery.settings;
    value.charge = {
      start = 75;
      stop = 80;
    };
  };
in
[
  {
    name = "the battery costs an activation to change";
    outcome = battery.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the battery is an option a flavor may leave out";
    outcome = battery.presence.name;
    expectation = "option";
  }
  {
    name = "the battery belongs to the authority of the machine";
    outcome = marker_names;
    expectation = [ "authority.machine" ];
  }
  {
    name = "the battery is one concept and has no entries";
    outcome = battery.entry;
    expectation = null;
  }
  {
    name = "the charge of the battery keeps its start and its stop";
    outcome = settings.charge;
    expectation = {
      start = 75;
      stop = 80;
    };
  }
  {
    name = "the battery a flavor reports is the first battery of the kernel by default";
    outcome = settings.device;
    expectation = "BAT0";
  }
  {
    name = "the battery offers its device";
    outcome = attrNames battery.interface.fields;
    expectation = [ "device" ];
  }
  {
    name = "a charge without its stop misses a field";
    outcome = setting_variants { charge.start = 75; };
    expectation = [ "field_absence" ];
  }
  {
    name = "a setting that the port does not declare is refused";
    outcome = setting_variants {
      charge = {
        start = 75;
        stop = 80;
      };
      unknown = true;
    };
    expectation = [ "field_excess" ];
  }
]
