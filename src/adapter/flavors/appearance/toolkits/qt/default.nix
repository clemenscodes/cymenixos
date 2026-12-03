{ cymenixos, ... }:
let
  inherit (builtins) concatStringsSep;
  inherit (cymenixos)
    adapter
    concern
    contribution
    ports
    ;
  inherit (cymenixos.packages)
    kdePackages
    lib
    libsForQt5
    qt5
    qt6
    writeText
    ;
  inherit (lib) nameValuePair optional;
  inherit (cymenixos.ports) preferences;
  platforms = {
    wayland = "wayland;xcb";
    x11 = "xcb";
  };
  style_variables = [
    (nameValuePair "QT_QPA_PLATFORMTHEME" "qt5ct")
    (nameValuePair "QT_STYLE_OVERRIDE" "kvantum")
    (nameValuePair "QT_WAYLAND_DISABLE_WINDOWDECORATION" "1")
    (nameValuePair "QT_AUTO_SCREEN_SCALE_FACTOR" "1")
  ];
  programs = [
    libsForQt5.qtstyleplugin-kvantum
    kdePackages.qtstyleplugin-kvantum
    libsForQt5.qt5ct
    kdePackages.qt6ct
    qt5.qtwayland
    qt6.qtwayland
  ];
  line_text = lines: concatStringsSep "\n" lines + "\n";
  settings_entry = program: source: {
    path = ".config/${program}/${program}.conf";
    source = "${source}";
  };
in
adapter {
  port = ports.flavors.appearance.toolkits;
  name = "qt";
  receivers = [ preferences ];
  implementation =
    {
      node,
      dependencies,
      ...
    }:
    let
      inherit (dependencies) desktop;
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
      icons_lines = optional (icons != null) "icon_theme=${icons.name}";
      settings_lines = [
        "[Appearance]"
        "style=kvantum"
      ]
      ++ icons_lines;
      settings_file = writeText "qtct.conf" (line_text settings_lines);
      platform_variables = optional (desktop != null) (
        nameValuePair "QT_QPA_PLATFORM" platforms.${desktop.display_protocol}
      );
    in
    {
      inherit (icons_concern) errors;
      contributions = [
        (contribution preferences {
          inherit programs;
          files = [
            (settings_entry "qt5ct" settings_file)
            (settings_entry "qt6ct" settings_file)
          ];
          session.variables = platform_variables ++ style_variables;
        })
      ];
    };
}
