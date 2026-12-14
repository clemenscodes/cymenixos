{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    packages
    ports
    structure
    type
    ;
  inherit (builtins) readFile;
  inherit (packages) lib writeShellApplication writeText;
  inherit (lib) optionals;
  inherit (cymenixos.process) invocation;
  palette_template = readFile ./foreign_code/palette.tmTheme;
  theme_files =
    palette:
    let
      theme_file = writeText "palette.tmTheme" (
        cymenixos.appearance.palette_text palette palette_template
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
in
adapter {
  port = ports.flavors.applications.text.viewer;
  name = "bat";
  realizations = [ "home" ];
  kernel_interfaces = [ "linux" ];
  settings = structure "bat" {
    package = structure.field type.derivation { default = packages.bat; };
  };
  implementation =
    {
      node,
      settings,
      dependencies,
      entries,
      ...
    }:
    let
      inherit (settings) package;
      bound_theme_concern = cymenixos.concern {
        port = ports.flavors.appearance.theme;
        interface = dependencies.theme;
        exception = node.appearance.theme;
        path = [
          "appearance"
          "theme"
        ];
      };
      bound_theme = bound_theme_concern.value;
      files = optionals (bound_theme != null) (theme_files bound_theme.palette);
      cache_program = writeShellApplication {
        name = "bat-cache";
        runtimeInputs = [ package ];
        text = "bat cache --build > /dev/null";
      };
      cache_invocation = invocation "${cache_program}/bin/bat-cache" [ ];
    in
    {
      inherit (bound_theme_concern) errors;
      interface = {
        default_selection = node.default_viewer == entries.adapter;
        application = {
          command = "bat --color=always";
          media_types = [ "text/plain" ];
        };
        realization = {
          home = [
            {
              programs = [ package ];
              inherit files;
              activation = [ cache_invocation ];
            }
          ];
        };
      };
    };
}
