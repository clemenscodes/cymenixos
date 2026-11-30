{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (builtins) readFile toJSON;
  inherit (packages) lib writeText;
  inherit (lib) optional optionals;
  inherit (core.module_system)
    adapter
    contribution
    structure
    type
    ;
  inherit (ports) preferences;
  inherit (core.concern) binding;
  palette_template = readFile ./foreign_code/palette.json;
  palette_theme =
    palette:
    writeText "palette.json" (
      core.appearance.palette_text palette palette_template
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
  receivers = [ preferences ];
  settings = structure "opencode" {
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
      theme = binding {
        interface = dependencies.theme;
        exception = node.appearance.theme;
      };
      theme_errors = core.concern.errors {
        interface = dependencies.theme;
        exception = node.appearance.theme;
        path = [
          "appearance"
          "theme"
        ];
        key = ports.flavors.appearance.theme.key;
      };
      theme_presence = theme != null;
      instructions_file = writeText "AGENTS.md" node.instructions;
      instructions_entries = optional (node.instructions != null) {
        path = ".config/opencode/AGENTS.md";
        source = "${instructions_file}";
      };
    in
    {
      errors = theme_errors;
      contributions = [
        (contribution preferences {
          programs = [ settings.package ];
          files =
            optionals theme_presence (theme_entries (palette_theme theme.palette))
            ++ instructions_entries;
        })
      ];
    };
}
