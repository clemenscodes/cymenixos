{ cymenixos, ... }:
let
  inherit (builtins) attrNames;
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
    outcome = graphics.adapters.name;
    expectation = "multiple";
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
  {
    name = "graphics offer their session variables, the presence of Vulkan and their commands";
    outcome = {
      interface = attrNames graphics.interface.fields;
      commands = attrNames graphics.interface.fields.commands.type.fields;
    };
    expectation = {
      interface = [
        "commands"
        "session_variables"
        "vulkan"
      ];
      commands = [ "load" ];
    };
  }
  {
    name = "graphics without a command of the load state none";
    outcome = graphics.interface.fields.commands.type.fields.load.default;
    expectation = null;
  }
]
