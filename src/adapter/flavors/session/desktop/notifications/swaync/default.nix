{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (builtins) readFile replaceStrings;
  inherit (packages) swaynotificationcenter writeText;
  inherit (core.module_system) adapter contribution;
  inherit (ports.flavors.session) desktop;
  swaync_file = name: source: {
    path = ".config/swaync/${name}";
    inherit source;
  };
  palette_template = readFile ./foreign_code/palette.css;
  default_colors = readFile ./foreign_code/colors.css;
  style_template = readFile ./foreign_code/style.css;
in
adapter {
  port = desktop.notifications;
  name = "swaync";
  receivers = [ ports.preferences ];
  implementation =
    { node, dependencies, ... }:
    let
      theme = core.concern.binding {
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
      text_font = core.concern.binding {
        interface = dependencies.text_font;
        exception = node.appearance.fonts.text;
      };
      text_font_errors = core.concern.errors {
        interface = dependencies.text_font;
        exception = node.appearance.fonts.text;
        path = [
          "appearance"
          "fonts"
          "text"
        ];
        key = ports.flavors.appearance.fonts.text.key;
      };
      font = text_font.family or "sans-serif";
      theme_colors = core.appearance.palette_text theme.palette palette_template;
      colors = if theme == null then default_colors else theme_colors;
      style = writeText "style.css" (
        replaceStrings [ "@colors@" "@font@" ] [ colors font ] style_template
      );
    in
    {
      errors = theme_errors ++ text_font_errors;
      contributions = [
        (contribution ports.preferences {
          programs = [ swaynotificationcenter ];
          files = [
            (swaync_file "config.json" "${./foreign_code/config.json}")
            (swaync_file "style.css" "${style}")
          ];
        })
      ];
    };
}
