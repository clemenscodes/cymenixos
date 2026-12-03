_:
let
  inherit (builtins) match;
  configuration = import ../. {
    stdenvNoCC.mkDerivation = attributes: attributes;
    source = "/panel";
    theme_file = "/theme.qml";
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
]
