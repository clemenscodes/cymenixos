{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    contribution
    packages
    ports
    structure
    type
    ;
  inherit (builtins) readFile;
  inherit (packages)
    lib
    mpv
    mpvScripts
    writeText
    ;
  inherit (lib) optional;
  inherit (ports) preferences;
  inherit (structure) field;
  media_types = [
    "video/mp4"
    "video/x-matroska"
    "video/webm"
    "video/x-msvideo"
    "video/vnd.avi"
    "video/quicktime"
    "video/mpeg"
    "video/ogg"
    "video/3gpp"
    "video/3gpp2"
    "video/x-flv"
    "video/x-wmv"
    "video/x-ms-wmv"
    "video/x-ogm+ogg"
    "video/x-theora+ogg"
    "video/x-mkv"
  ];
  player_package = mpv.override { scripts = [ mpvScripts.mpris ]; };
  template = readFile ./foreign_code/mpv.conf;
  theme_configuration = palette: {
    path = ".config/mpv/mpv.conf";
    source = "${writeText "mpv.conf" (
      cymenixos.appearance.palette_text palette template
    )}";
  };
in
adapter {
  port = ports.flavors.applications.media.player;
  name = "mpv";
  receivers = [ preferences ];
  settings = structure "mpv" {
    package = field type.derivation { default = player_package; };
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
      configuration_files = optional (theme != null) (
        theme_configuration theme.palette
      );
    in
    {
      inherit (theme_concern) errors;
      interface.default = node.default_player == entries.adapter;
      interface.application = {
        command = "mpv";
        desktop_entry = "mpv.desktop";
        inherit media_types;
      };
      contributions = [
        (contribution preferences {
          programs = [ settings.package ];
          files = configuration_files ++ [
            {
              path = ".config/mpv/input.conf";
              source = "${./foreign_code/input.conf}";
            }
            {
              path = ".config/mpv/scripts/merge-audio-tracks.lua";
              source = "${./foreign_code/merge-audio-tracks.lua}";
            }
          ];
        })
      ];
    };
}
