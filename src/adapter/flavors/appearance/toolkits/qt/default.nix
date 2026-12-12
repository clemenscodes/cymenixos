{ cymenixos, ... }:
let
  inherit (builtins) concatStringsSep readFile;
  inherit (cymenixos)
    adapter
    concern
    contribution
    ports
    structure
    type
    ;
  inherit (cymenixos.packages)
    kdePackages
    lib
    libsForQt5
    qt5
    qt6
    writeText
    ;
  inherit (lib) nameValuePair optional optionals;
  inherit (cymenixos.ports) preferences;
  inherit (structure) field;
  platforms = {
    wayland = "wayland;xcb";
    x11 = "xcb";
  };
  decorations = type.enumeration [
    "presence"
    "absence"
  ];
  theme_variable = nameValuePair "QT_QPA_PLATFORMTHEME" "qt5ct";
  scaling_variable = nameValuePair "QT_AUTO_SCREEN_SCALE_FACTOR" "1";
  programs = [
    libsForQt5.qtstyleplugin-kvantum
    kdePackages.qtstyleplugin-kvantum
    libsForQt5.qt5ct
    kdePackages.qt6ct
    qt5.qtwayland
    qt6.qtwayland
  ];
  font_value = font: "\"${font.family},${toString font.size},-1,5,50,0,0,0,0,0\"";
  line_text = lines: concatStringsSep "\n" lines + "\n";
  colors_template = readFile ./foreign_code/colors.conf;
  settings_entry = program: source: {
    path = ".config/${program}/${program}.conf";
    source = "${source}";
  };
in
adapter {
  port = ports.flavors.appearance.toolkits;
  name = "qt";
  receivers = [ preferences ];
  settings = structure "qt" {
    style = field (type.option type.text) { default = null; };
    window_decoration = field (type.option decorations) { default = null; };
  };
  implementation =
    {
      node,
      settings,
      dependencies,
      ...
    }:
    let
      inherit (dependencies) desktop;
      inherit (settings) style window_decoration;
      icons_concern = concern {
        port = ports.flavors.appearance.icons;
        interface = dependencies.icons;
        exception = node.appearance.icons;
        path = [
          "appearance"
          "icons"
        ];
      };
      icons = icons_concern.value;
      theme_concern = concern {
        port = ports.flavors.appearance.theme;
        interface = dependencies.theme;
        exception = node.appearance.theme;
        path = [
          "appearance"
          "theme"
        ];
      };
      theme = theme_concern.value;
      font_concern = concern {
        port = ports.flavors.appearance.fonts.text;
        interface = dependencies.fonts.text;
        exception = node.appearance.fonts.text;
        path = [
          "appearance"
          "fonts"
          "text"
        ];
      };
      font = font_concern.value;
      monospace_concern = concern {
        port = ports.flavors.appearance.fonts.monospace;
        interface = dependencies.fonts.monospace;
        exception = node.appearance.fonts.monospace;
        path = [
          "appearance"
          "fonts"
          "monospace"
        ];
      };
      monospace_font = monospace_concern.value;
      style_presence = style != null;
      style_lines = optional style_presence "style=${style}";
      icons_lines = optional (icons != null) "icon_theme=${icons.name}";
      colors_file = writeText "colors.conf" (
        cymenixos.appearance.palette_text theme.palette colors_template
      );
      colors_lines = optionals (theme != null) [
        "custom_palette=true"
        "color_scheme_path=${colors_file}"
      ];
      font_entries =
        optional (font != null) "general=${font_value font}"
        ++ optional (monospace_font != null) "fixed=${font_value monospace_font}";
      font_lines = optionals (font_entries != [ ]) ([ "[Fonts]" ] ++ font_entries);
      settings_lines = [
        "[Appearance]"
      ]
      ++ style_lines
      ++ icons_lines
      ++ colors_lines
      ++ font_lines;
      settings_file = writeText "qtct.conf" (line_text settings_lines);
      platform_variables = optional (desktop != null) (
        nameValuePair "QT_QPA_PLATFORM" platforms.${desktop.display_protocol}
      );
      style_variables = optional style_presence (
        nameValuePair "QT_STYLE_OVERRIDE" style
      );
      decoration_variables = optional (window_decoration == "absence") (
        nameValuePair "QT_WAYLAND_DISABLE_WINDOWDECORATION" "1"
      );
    in
    {
      errors =
        icons_concern.errors
        ++ theme_concern.errors
        ++ font_concern.errors
        ++ monospace_concern.errors;
      contributions = [
        (contribution preferences {
          inherit programs;
          files = [
            (settings_entry "qt5ct" settings_file)
            (settings_entry "qt6ct" settings_file)
          ];
          session.variables =
            platform_variables
            ++ [ theme_variable ]
            ++ style_variables
            ++ decoration_variables
            ++ [ scaling_variable ];
        })
      ];
    };
}
