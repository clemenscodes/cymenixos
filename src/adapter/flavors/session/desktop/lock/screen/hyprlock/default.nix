{ cymenixos, ... }:
let
  inherit (builtins) readFile replaceStrings;
  inherit (packages)
    coreutils
    findutils
    gnused
    hyprlock
    procps
    lib
    writeShellApplication
    writeText
    ;
  inherit (lib) getExe;
  inherit (cymenixos)
    adapter
    contribution
    packages
    ports
    structure
    type
    ;
  inherit (ports.flavors.session) desktop;
  inherit (ports.flavors.security.authentication) stack;
  template = readFile ./foreign_code/hyprlock.conf;
  lock_template = readFile ./foreign_code/lock.sh;
  authentication_service = {
    name = "hyprlock";
    session = null;
  };
  default_palette = {
    background = "000000";
    foreground = "ffffff";
    accent = "8aadf4";
    selection = "363a4f";
    error = "ed8796";
    warning = "eed49f";
  };
  hex = color: replaceStrings [ "#" ] [ "" ] color;
  avatar_text = avatar: accent: ''

    image {
      monitor=
      path=${avatar}
      size=100
      border_color=rgb(${accent})
      position=0, 75
      halign=center
      valign=center
    }
  '';
in
adapter {
  port = desktop.lock.screen;
  name = "hyprlock";
  settings = structure "hyprlock" {
    avatar = structure.field (type.option type.text) { default = null; };
  };
  receivers = [
    stack
    ports.preferences
  ];
  implementation =
    {
      node,
      settings,
      dependencies,
      ...
    }:
    let
      theme_concern = cymenixos.concern {
        port = ports.flavors.appearance.theme;
        interface = dependencies.theme;
        exception = node.appearance.theme;
        path = [
          "appearance"
          "theme"
        ];
      };
      theme = theme_concern.value;
      palette =
        if theme == null then
          default_palette
        else
          {
            inherit (theme.palette)
              background
              foreground
              accent
              selection
              ;
            error = theme.palette.states.error;
            warning = theme.palette.states.warning;
          };
      avatar_block =
        if settings.avatar == null then
          ""
        else
          avatar_text settings.avatar (hex palette.accent);
      inherit (dependencies) directories;
      wallpapers =
        if directories == null then "" else directories.paths.wallpapers or "";
      configuration = writeText "hyprlock.conf" (
        replaceStrings
          [
            "@avatar@"
            "@base@"
            "@text@"
            "@accent@"
            "@surface@"
            "@red@"
            "@yellow@"
          ]
          [
            avatar_block
            (hex palette.background)
            (hex palette.foreground)
            (hex palette.accent)
            (hex palette.selection)
            (hex palette.error)
            (hex palette.warning)
          ]
          template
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
          procps
        ];
        text = lock_text;
      };
    in
    {
      inherit (theme_concern) errors;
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
