_:
let
  inherit (builtins) match;
  configuration = import ../. {
    stdenvNoCC.mkDerivation = attributes: attributes;
    source = "/panel";
    theme_file = "/theme.qml";
    power_menu_file = "/power_menu.qml";
    widgets_file = "/widgets.qml";
    settings_file = "/settings.qml";
  };
in
[
  {
    name = "the configuration of the panel is its source";
    outcome = {
      inherit (configuration) name src dontBuild;
    };
    expectation = {
      name = "cymenix";
      src = "/panel";
      dontBuild = true;
    };
  }
  {
    name = "the theme file of the flavor replaces the theme of the source";
    outcome =
      match ".*cp \"/theme.qml\" \"[$]out/Theme.qml\".*" configuration.installPhase
      != null;
    expectation = true;
  }
  {
    name = "the power menu of the flavor replaces the power menu of the source";
    outcome =
      match ".*cp \"/power_menu.qml\" \"[$]out/PowerMenu.qml\".*" configuration.installPhase
      != null;
    expectation = true;
  }
  {
    name = "the settings of the flavor replace the settings of the source";
    outcome =
      match ".*cp \"/settings.qml\" \"[$]out/Settings.qml\".*" configuration.installPhase
      != null;
    expectation = true;
  }
  {
    name = "the widgets of the flavor replace the widgets of the source";
    outcome =
      match ".*cp \"/widgets.qml\" \"[$]out/Widgets.qml\".*" configuration.installPhase
      != null;
    expectation = true;
  }
]
