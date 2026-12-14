{ cymenixos, ... }:
let
  inherit (builtins) attrNames;
  backlight = import ../. { inherit cymenixos; };
  marker_name = marker: marker.name;
in
[
  {
    name = "the backlight of a flavor is an option";
    outcome = backlight.adapters.name;
    expectation = "optional";
  }
  {
    name = "a change of the backlight needs an activation";
    outcome = backlight.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the backlight belongs to the machine";
    outcome = map marker_name backlight.markers;
    expectation = [ "authority.machine" ];
  }
  {
    name = "the backlight has no settings of its own";
    outcome = backlight.settings.fields;
    expectation = { };
  }
  {
    name = "the backlight offers its level, its setting, its dimming and its restoration";
    outcome = attrNames backlight.interface.fields.commands.type.fields;
    expectation = [
      "dimming"
      "level"
      "restoration"
      "setting"
    ];
  }
]
