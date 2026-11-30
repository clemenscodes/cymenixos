{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (packages)
    kdePackages
    lib
    libsForQt5
    qt5
    qt6
    ;
  inherit (lib) nameValuePair optional;
  inherit (core.module_system) adapter contribution;
  inherit (ports) preferences;
  platforms = {
    wayland = "wayland;xcb";
    x11 = "xcb";
  };
  style_variables = [
    (nameValuePair "QT_QPA_PLATFORMTHEME" "kvantum")
    (nameValuePair "QT_STYLE_OVERRIDE" "kvantum")
    (nameValuePair "QT_WAYLAND_DISABLE_WINDOWDECORATION" "1")
    (nameValuePair "QT_AUTO_SCREEN_SCALE_FACTOR" "1")
  ];
  programs = [
    libsForQt5.qtstyleplugin-kvantum
    kdePackages.qtstyleplugin-kvantum
    libsForQt5.qt5ct
    qt5.qtwayland
    qt6.qtwayland
  ];
in
adapter {
  port = ports.flavors.appearance.toolkits;
  name = "qt";
  receivers = [ preferences ];
  implementation =
    { dependencies, ... }:
    let
      inherit (dependencies) desktop;
      platform_variables = optional (desktop != null) (
        nameValuePair "QT_QPA_PLATFORM" platforms.${desktop.display_protocol}
      );
    in
    {
      contributions = [
        (contribution preferences {
          inherit programs;
          session.variables = platform_variables ++ style_variables;
        })
      ];
    };
}
