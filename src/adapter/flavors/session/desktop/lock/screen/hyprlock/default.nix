{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (builtins) readFile replaceStrings;
  inherit (packages)
    coreutils
    findutils
    gnused
    hyprlock
    lib
    writeShellApplication
    writeText
    ;
  inherit (lib) getExe;
  inherit (core.module_system) adapter contribution;
  inherit (ports.flavors.session) desktop;
  inherit (ports.flavors.security.authentication) stack;
  template = readFile ./foreign_code/hyprlock.conf;
  lock_template = readFile ./foreign_code/lock.sh;
  authentication_service = {
    name = "hyprlock";
    session = null;
  };
  default_color = "rgb(000000)";
in
adapter {
  port = desktop.lock.screen;
  name = "hyprlock";
  receivers = [
    stack
    ports.preferences
  ];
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
      background = replaceStrings [ "#" ] [ "" ] theme.palette.background;
      color = if theme == null then default_color else "rgb(${background})";
      inherit (dependencies) directories;
      wallpapers =
        if directories == null then "" else directories.paths.wallpapers or "";
      configuration = writeText "hyprlock.conf" (
        replaceStrings [ "@color@" ] [ color ] template
      );
      lock_text =
        replaceStrings
          [ "@wallpapers@" "@configuration@" ]
          [
            wallpapers
            "${configuration}"
          ]
          lock_template;
      lock = writeShellApplication {
        name = "lock-screen";
        runtimeInputs = [
          coreutils
          findutils
          gnused
          hyprlock
        ];
        text = lock_text;
      };
    in
    {
      errors = theme_errors;
      interface.command = getExe lock;
      contributions = [
        (contribution stack { services = [ authentication_service ]; })
        (contribution ports.preferences {
          programs = [
            hyprlock
            lock
          ];
        })
      ];
    };
}
