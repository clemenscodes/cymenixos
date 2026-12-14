{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    packages
    ports
    structure
    type
    ;
  inherit (builtins) readFile toJSON;
  inherit (packages) lib writeText;
  inherit (lib) optional optionals;
  palette_template = readFile ./foreign_code/palette.json;
  palette_theme =
    palette:
    writeText "palette.json" (
      cymenixos.appearance.palette_text palette palette_template
    );
  theme_name = "palette";
  theme_entries =
    theme_file:
    let
      terminal_configuration = writeText "tui.json" (toJSON {
        "$schema" = "https://opencode.ai/tui.json";
        theme = theme_name;
      });
    in
    [
      {
        path = ".config/opencode/themes/${theme_name}.json";
        source = "${theme_file}";
      }
      {
        path = ".config/opencode/tui.json";
        source = "${terminal_configuration}";
      }
    ];
in
adapter {
  port = ports.flavors.applications.development.assistants;
  name = "opencode";
  realizations = [ "home" ];
  kernel_interfaces = [ "linux" ];
  dependencies = {
    theme = type.option (type.adapter ports.flavors.appearance.theme);
  };
  settings = structure "opencode" {
    appearance = structure.field cymenixos.appearance.structures.exception {
      default = { };
    };
    package = structure.field type.derivation { default = packages.opencode; };
  };
  implementation =
    {
      node,
      settings,
      dependencies,
      ...
    }:
    let
      theme_concern = cymenixos.concern {
        port = ports.flavors.appearance.theme;
        interface = dependencies.theme;
        exception = settings.appearance.theme;
        path = [
          "appearance"
          "theme"
        ];
      };
      theme = theme_concern.value;
      theme_presence = theme != null;
      instructions_file = writeText "AGENTS.md" node.instructions;
      instructions_entries = optional (node.instructions != null) {
        path = ".config/opencode/AGENTS.md";
        source = "${instructions_file}";
      };
    in
    {
      inherit (theme_concern) errors;
      interface.realization = {
        home = [
          {
            programs = [ settings.package ];
            files =
              optionals theme_presence (theme_entries (palette_theme theme.palette))
              ++ instructions_entries;
          }
        ];
      };
    };
}
