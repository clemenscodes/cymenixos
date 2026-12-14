{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    packages
    ports
    structure
    type
    ;
  inherit (builtins)
    concatStringsSep
    head
    readFile
    replaceStrings
    split
    ;
  inherit (packages) lib writeText;
  inherit (lib)
    concatStrings
    mapAttrsToList
    optional
    optionalString
    ;
  inherit (structure) field list_field;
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
  template = readFile ./foreign_code/mpv.conf;
  option_line = name: value: "${name}=${value}\n";
  quoted_line = name: value: "${name}='${value}'\n";
  locale_tag =
    locale: replaceStrings [ "_" ] [ "-" ] (head (split "[.@]" locale));
  binding_line = key: command: "${key} ${command}\n";
  screenshot_directories = type.enumeration [
    "collection"
    "working_directory"
  ];
  screenshots = structure "mpv screenshots" {
    directory = field screenshot_directories { default = "collection"; };
  };
  mixture_file = {
    path = ".config/mpv/scripts/merge-audio-tracks.lua";
    source = "${./foreign_code/merge-audio-tracks.lua}";
  };
  command = "mpv";
in
adapter {
  port = ports.flavors.applications.media.player;
  name = "mpv";
  realizations = [
    "applications"
    "home"
  ];
  kernel_interfaces = [ "linux" ];
  dependencies.directories = type.option (
    type.adapter ports.flavors.applications.files.directories
  );
  settings = structure "mpv" {
    screenshots = field screenshots { default = { }; };
    package = field type.derivation { default = packages.mpv; };
    scripts = list_field type.derivation;
    bindings = field (type.map type.text) { default = { }; };
    options = field (type.map type.text) { default = { }; };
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
      inherit (settings) scripts bindings options;
      theme_presence = theme != null;
      theme_text = optionalString theme_presence (
        cymenixos.appearance.palette_text theme.palette template
      );
      font_concern = cymenixos.concern {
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
      font_text = optionalString (font != null) (
        quoted_line "osd-font" font.family + quoted_line "sub-font" font.family
      );
      screenshot_path = dependencies.directories.paths.screenshots or null;
      screenshot_presence =
        settings.screenshots.directory == "collection" && screenshot_path != null;
      screenshot_text = optionalString screenshot_presence (
        quoted_line "screenshot-dir" "~/${screenshot_path}"
      );
      inherit (dependencies) region;
      language_presence = node.languages == "region" && region != null;
      language_tags = [
        region.language.tag
      ]
      ++ map locale_tag region.fallback_languages;
      language_list = concatStringsSep "," language_tags;
      language_text = optionalString language_presence (
        option_line "alang" language_list + option_line "slang" language_list
      );
      option_text = concatStrings (mapAttrsToList option_line options);
      configuration_text = concatStrings [
        theme_text
        font_text
        screenshot_text
        language_text
        option_text
      ];
      configuration_files = optional (configuration_text != "") {
        path = ".config/mpv/mpv.conf";
        source = "${writeText "mpv.conf" configuration_text}";
      };
      binding_text = concatStrings (mapAttrsToList binding_line bindings);
      binding_files = optional (bindings != { }) {
        path = ".config/mpv/input.conf";
        source = "${writeText "input.conf" binding_text}";
      };
      mixture_files = optional (node.audio.tracks == "mixture") mixture_file;
      package =
        if scripts == [ ] then
          settings.package
        else
          settings.package.override { inherit scripts; };
    in
    {
      errors = theme_concern.errors ++ font_concern.errors;
      interface = {
        default_selection = node.default_player == entries.adapter;
        application = {
          inherit command;
          inherit media_types;
        };
        realization = {
          applications = {
            inherit command;
            desktop_entry = "mpv.desktop";
          };
          home = [
            {
              programs = [ package ];
              files = configuration_files ++ binding_files ++ mixture_files;
            }
          ];
        };
      };
    };
}
