{ cymenixos, ... }:
let
  inherit (cymenixos) type;
  graphics = import ../. { inherit cymenixos; };
  marker_names = map (marker: marker.name) graphics.markers;
  setting_variants =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = graphics.settings;
        inherit value;
      }
    );
in
[
  {
    name = "every graphics device is an entry named by its device";
    outcome = graphics.entry;
    expectation = "device";
  }
  {
    name = "graphics cost an activation to change";
    outcome = graphics.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "graphics are an option a flavor may leave out";
    outcome = graphics.presence.name;
    expectation = "option";
  }
  {
    name = "graphics belong to the authority of the machine";
    outcome = marker_names;
    expectation = [ "authority.machine" ];
  }
  {
    name = "a setting that the port of graphics does not declare is refused";
    outcome = setting_variants { unknown = true; };
    expectation = [ "field_excess" ];
  }
]
