{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    error
    packages
    ports
    structure
    type
    ;
  inherit (builtins)
    any
    attrNames
    concatMap
    concatStringsSep
    listToAttrs
    filter
    readFile
    replaceStrings
    ;
  inherit (packages) lib mpc writeText;
  inherit (lib)
    attrByPath
    concatMapStrings
    concatStrings
    flip
    hasInfix
    mapAttrsToList
    optional
    optionals
    splitString
    ;
  inherit (cymenixos.selection) default_interface;
  inherit (ports.flavors.applications.text) editors;
  inherit (structure) field list_field option_field;
  inherit (cymenixos.process.structures) duration;
  visualized_player = packages.ncmpcpp.override {
    visualizerSupport = true;
    clockSupport = true;
  };
  binding = structure "ncmpcpp binding" {
    key = field type.text { };
    actions = field (type.list type.text) { };
  };
  template = readFile ./foreign_code/config;
  visualizer_template = readFile ./foreign_code/visualizer;
  visualizer_placeholders = [ "@visualizer_data_source@" ];
  library_placeholders = [ "@music_directory@" ];
  editor_placeholders = [
    "@external_editor@"
    "@console_editor@"
  ];
  editor_line = line: any (flip hasInfix line) editor_placeholders;
  editor_absence = line: !(editor_line line);
  editor_free_text =
    text:
    let
      lines = splitString "\n" text;
    in
    concatStringsSep "\n" (filter editor_absence lines);
  console_values = {
    terminal = "yes";
    window = "no";
  };
  editor_values = editor: [
    editor.application.command
    console_values.${editor.surface}
  ];
  editor_text =
    editor: text:
    if editor == null then
      editor_free_text text
    else
      replaceStrings editor_placeholders (editor_values editor) text;
  visualizer_text =
    source:
    replaceStrings visualizer_placeholders [ "~/${source}" ] visualizer_template;
  display_modes = {
    list = "classic";
    columns = "columns";
  };
  display_mode = type.enumeration (attrNames display_modes);
  screens = type.enumeration [
    "playlist"
    "browser"
    "search_engine"
    "media_library"
    "playlist_editor"
    "tag_editor"
    "outputs"
    "visualizer"
    "clock"
    "lyrics"
  ];
  tags = type.enumeration [
    "artist"
    "album_artist"
    "date"
    "genre"
    "composer"
    "performer"
  ];
  visualizer_kinds = {
    spectrum = "spectrum";
    wave = "wave";
    filled_wave = "wave_filled";
    ellipse = "ellipse";
  };
  visualizer = structure "ncmpcpp visualizer" {
    source = option_field type.text;
    kind = option_field (type.enumeration (attrNames visualizer_kinds));
  };
  header_formats = structure "ncmpcpp header formats" {
    first_line = option_field type.text;
    second_line = option_field type.text;
  };
  song_formats = structure "ncmpcpp song formats" {
    library = option_field type.text;
    list = option_field type.text;
    status = option_field type.text;
  };
  formats = structure "ncmpcpp formats" {
    header = field header_formats { default = { }; };
    song = field song_formats { default = { }; };
  };
  display = structure "ncmpcpp display" {
    browser = option_field display_mode;
    playlist = option_field display_mode;
    startup_screen = option_field screens;
    volume_level = option_field type.boolean;
  };
  item_marks = structure "ncmpcpp item marks" {
    prefix = option_field type.text;
    suffix = option_field type.text;
  };
  current_item = structure "ncmpcpp current item" {
    prefix = option_field type.text;
    suffix = option_field type.text;
    inactive_column = field item_marks { default = { }; };
  };
  colors = structure "ncmpcpp colors" {
    empty_tag = option_field type.text;
    main_window = option_field type.text;
  };
  progress_bar = structure "ncmpcpp progress bar" {
    look = option_field type.text;
    color = option_field type.text;
    elapsed_color = option_field type.text;
  };
  status_bar = structure "ncmpcpp status bar" {
    color = option_field type.text;
    time_color = option_field type.text;
  };
  media_library = structure "ncmpcpp media library" {
    primary_tag = option_field tags;
    date_separation = option_field type.boolean;
  };
  sorting = structure "ncmpcpp sorting" {
    leading_article_omission = option_field type.boolean;
  };
  lyrics = structure "ncmpcpp lyrics" {
    directory = option_field type.text;
  };
  messages = structure "ncmpcpp messages" {
    delay = option_field duration;
  };
  server = structure "ncmpcpp server" {
    connection_timeout = option_field duration;
    crossfade = option_field duration;
  };
  text_value = value: value;
  answer_value = value: if value then "yes" else "no";
  seconds_value = value: toString (value.milliseconds / 1000);
  table_value = table: value: table.${value};
  option_specifications = [
    {
      path = [
        "formats"
        "header"
        "first_line"
      ];
      name = "alternative_header_first_line_format";
      value = text_value;
    }
    {
      path = [
        "formats"
        "header"
        "second_line"
      ];
      name = "alternative_header_second_line_format";
      value = text_value;
    }
    {
      path = [
        "formats"
        "song"
        "library"
      ];
      name = "song_library_format";
      value = text_value;
    }
    {
      path = [
        "formats"
        "song"
        "list"
      ];
      name = "song_list_format";
      value = text_value;
    }
    {
      path = [
        "formats"
        "song"
        "status"
      ];
      name = "song_status_format";
      value = text_value;
    }
    {
      path = [
        "display"
        "browser"
      ];
      name = "browser_display_mode";
      value = table_value display_modes;
    }
    {
      path = [
        "display"
        "playlist"
      ];
      name = "playlist_display_mode";
      value = table_value display_modes;
    }
    {
      path = [
        "display"
        "startup_screen"
      ];
      name = "startup_screen";
      value = text_value;
    }
    {
      path = [
        "display"
        "volume_level"
      ];
      name = "display_volume_level";
      value = answer_value;
    }
    {
      path = [
        "current_item"
        "prefix"
      ];
      name = "current_item_prefix";
      value = text_value;
    }
    {
      path = [
        "current_item"
        "suffix"
      ];
      name = "current_item_suffix";
      value = text_value;
    }
    {
      path = [
        "current_item"
        "inactive_column"
        "prefix"
      ];
      name = "current_item_inactive_column_prefix";
      value = text_value;
    }
    {
      path = [
        "current_item"
        "inactive_column"
        "suffix"
      ];
      name = "current_item_inactive_column_suffix";
      value = text_value;
    }
    {
      path = [
        "colors"
        "empty_tag"
      ];
      name = "empty_tag_color";
      value = text_value;
    }
    {
      path = [
        "colors"
        "main_window"
      ];
      name = "main_window_color";
      value = text_value;
    }
    {
      path = [
        "progress_bar"
        "look"
      ];
      name = "progressbar_look";
      value = text_value;
    }
    {
      path = [
        "progress_bar"
        "color"
      ];
      name = "progressbar_color";
      value = text_value;
    }
    {
      path = [
        "progress_bar"
        "elapsed_color"
      ];
      name = "progressbar_elapsed_color";
      value = text_value;
    }
    {
      path = [
        "status_bar"
        "color"
      ];
      name = "statusbar_color";
      value = text_value;
    }
    {
      path = [
        "status_bar"
        "time_color"
      ];
      name = "statusbar_time_color";
      value = text_value;
    }
    {
      path = [
        "media_library"
        "primary_tag"
      ];
      name = "media_library_primary_tag";
      value = text_value;
    }
    {
      path = [
        "media_library"
        "date_separation"
      ];
      name = "media_library_albums_split_by_date";
      value = answer_value;
    }
    {
      path = [
        "sorting"
        "leading_article_omission"
      ];
      name = "ignore_leading_the";
      value = answer_value;
    }
    {
      path = [
        "lyrics"
        "directory"
      ];
      name = "lyrics_directory";
      value = text_value;
    }
    {
      path = [
        "messages"
        "delay"
      ];
      name = "message_delay_time";
      value = seconds_value;
    }
    {
      path = [
        "server"
        "connection_timeout"
      ];
      name = "mpd_connection_timeout";
      value = seconds_value;
    }
    {
      path = [
        "server"
        "crossfade"
      ];
      name = "mpd_crossfade_time";
      value = seconds_value;
    }
    {
      path = [
        "visualizer"
        "kind"
      ];
      name = "visualizer_type";
      value = table_value visualizer_kinds;
    }
  ];
  stated_option =
    settings: specification:
    let
      value = attrByPath specification.path null settings;
    in
    optional (value != null) {
      inherit (specification) name;
      value = specification.value value;
    };
  stated_options =
    settings:
    listToAttrs (concatMap (stated_option settings) option_specifications);
  library_text =
    library: replaceStrings library_placeholders [ library.directory ] template;
  option_line = name: value: "${name}=${value}\n";
  action_line = action: "  ${action}\n";
  binding_text = stated_binding: ''
    def_key "${stated_binding.key}"
    ${concatMapStrings action_line stated_binding.actions}'';
  server_absence = error.mismatch.type {
    path = [ "servers" ];
    expectation = "one server of music or a default server";
    finding = "none";
  };
  configuration_text =
    server: editors: settings:
    let
      editor = if settings.editor then default_interface editors else null;
      base_text = editor_text editor (library_text server.library);
      inherit (settings.visualizer) source;
      visualizer_lines = if source == null then "" else visualizer_text source;
      option_text = concatStrings (
        mapAttrsToList option_line (stated_options settings)
      );
    in
    base_text + visualizer_lines + option_text;
in
adapter {
  port = ports.flavors.applications.media.music.player;
  name = "ncmpcpp";
  kernel_interfaces = [ "linux" ];
  realizations = [ "home" ];
  dependencies = {
    editors = type.map (type.adapter editors);
  };
  settings = structure "ncmpcpp" {
    package = field type.derivation { default = visualized_player; };
    formats = field formats { default = { }; };
    display = field display { default = { }; };
    current_item = field current_item { default = { }; };
    colors = field colors { default = { }; };
    progress_bar = field progress_bar { default = { }; };
    status_bar = field status_bar { default = { }; };
    media_library = field media_library { default = { }; };
    sorting = field sorting { default = { }; };
    lyrics = field lyrics { default = { }; };
    messages = field messages { default = { }; };
    server = field server { default = { }; };
    bindings = list_field binding;
    editor = field type.boolean { default = true; };
    visualizer = field visualizer { default = { }; };
  };
  implementation =
    { settings, dependencies, ... }:
    let
      inherit (settings) bindings;
      server = default_interface dependencies.servers;
      server_presence = server != null;
      configuration = writeText "config" (
        configuration_text server dependencies.editors settings
      );
      binding_file = writeText "bindings" (concatMapStrings binding_text bindings);
      binding_files = optional (bindings != [ ]) {
        path = ".config/ncmpcpp/bindings";
        source = "${binding_file}";
      };
    in
    {
      errors = optional (!server_presence) server_absence;
      interface.realization.home = optionals server_presence [
        {
          programs = [
            settings.package
            mpc
          ];
          files = [
            {
              path = ".config/ncmpcpp/config";
              source = "${configuration}";
            }
          ]
          ++ binding_files;
        }
      ];
    };
}
