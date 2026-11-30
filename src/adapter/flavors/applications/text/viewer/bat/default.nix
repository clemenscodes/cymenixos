{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (builtins) readFile;
  inherit (packages) lib writeText;
  inherit (lib) optionals;
  inherit (core.module_system)
    adapter
    contribution
    structure
    type
    ;
  inherit (core.process) program_step;
  inherit (core.concern) binding;
  inherit (ports) preferences;
  palette_template = readFile ./foreign_code/palette.tmTheme;
  theme_files =
    palette:
    let
      theme_file = writeText "palette.tmTheme" (
        core.appearance.palette_text palette palette_template
      );
    in
    [
      {
        path = ".config/bat/config";
        source = "${./foreign_code/config}";
      }
      {
        path = ".config/bat/themes/palette.tmTheme";
        source = "${theme_file}";
      }
    ];
  cache_arguments = [
    "cache"
    "--build"
  ];
in
adapter {
  port = ports.flavors.applications.text.viewer;
  name = "bat";
  receivers = [ preferences ];
  settings = structure "bat" {
    package = structure.field type.derivation { default = packages.bat; };
  };
  implementation =
    {
      node,
      settings,
      dependencies,
      ...
    }:
    let
      inherit (settings) package;
      bound_theme = binding {
        interface = dependencies.theme;
        exception = node.appearance.theme;
      };
      bound_theme_errors = core.concern.errors {
        interface = dependencies.theme;
        exception = node.appearance.theme;
        path = [
          "appearance"
          "theme"
        ];
        key = ports.flavors.appearance.theme.key;
      };
      files = optionals (bound_theme != null) (theme_files bound_theme.palette);
      program = "${package}/bin/bat";
      cache_step = program_step "bat_cache" program cache_arguments [ ];
    in
    {
      errors = bound_theme_errors;
      interface = {
        command = "bat --color=always";
        desktop_entry = null;
        media_types = [ "text/plain" ];
      };
      contributions = [
        (contribution preferences {
          programs = [ package ];
          inherit files;
          activation.steps = [ cache_step ];
        })
      ];
    };
}
