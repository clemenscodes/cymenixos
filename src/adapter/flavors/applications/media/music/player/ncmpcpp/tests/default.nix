{
  cymenixos,
  fixture,
}:
let
  inherit (cymenixos) type;
  inherit (builtins)
    attrNames
    concatStringsSep
    filter
    match
    readFile
    replaceStrings
    ;
  inherit (cymenixos.packages) lib writeText;
  inherit (lib) hasInfix splitString;
  inherit (fixture)
    instance
    program_names
    entry_paths
    file_source
    second_capture
    ;
  player_node = cymenixos.tree.nodes."flavors/applications/media/music/player";
  inherit (player_node.adapters) ncmpcpp;
  key = "media.music.player.adapters.ncmpcpp";
  music = {
    server = {
      default_server = "mpd";
      adapter = [ "mpd" ];
    };
    player.adapter = [ "ncmpcpp" ];
  };
  directories.adapter = "xdg_user_dirs";
  flavor_player =
    applications:
    instance {
      applications = {
        files = { inherit directories; };
      }
      // applications;
      inherit key;
    };
  player = flavor_player { media.music = music; };
  homes = player.realization.home;
  declared_player = flavor_player {
    media.music = music // {
      player = music.player // {
        adapters.ncmpcpp = {
          visualizer.kind = "spectrum";
          display.startup_screen = "media_library";
          bindings = [
            {
              key = "l";
              actions = [ "enter_directory" ];
            }
            {
              key = "l";
              actions = [
                "run_action"
                "play_item"
              ];
            }
          ];
        };
      };
    };
  };
  filled_settings = cymenixos.filling {
    type = ncmpcpp.settings;
    value = { };
  };
  lonely_player = flavor_player {
    media.music.player.adapter = [ "ncmpcpp" ];
  };
  library_player =
    directory:
    flavor_player {
      media.music = music;
      files.directories = directories // {
        locations.music = directory;
      };
    };
  configuration_path = ".config/ncmpcpp/config";
  template = readFile ../foreign_code/config;
  visualizer_template = readFile ../foreign_code/visualizer;
  editor_absence =
    line: !(hasInfix "@external_editor@" line || hasInfix "@console_editor@" line);
  editor_free_text =
    text: concatStringsSep "\n" (filter editor_absence (splitString "\n" text));
  editor_text =
    editor: text:
    if editor == null then
      editor_free_text text
    else
      replaceStrings
        [ "@external_editor@" "@console_editor@" ]
        [ editor.external editor.console ]
        text;
  visualizer_text =
    replaceStrings [ "@visualizer_data_source@" ] [ "~/.config/mpd/fifo" ]
      visualizer_template;
  configuration_text =
    {
      directory ? "Music",
      editor ? null,
    }:
    let
      library_text = replaceStrings [ "@music_directory@" ] [ directory ] template;
    in
    editor_text editor library_text;
  visualizer_player = flavor_player {
    media.music = music // {
      player = music.player // {
        adapters.ncmpcpp.visualizer.source = ".config/mpd/fifo";
      };
    };
  };
  text_source = text: "${writeText "config" text}";
  configuration_source =
    stated_player: file_source configuration_path stated_player.realization.home;
  setting_value =
    name: text: second_capture (match "(.*\n)?${name}=([^\n]*)\n.*" text);
  library_text = configuration_text { directory = "Tunes"; };
  editor_player =
    editors:
    flavor_player {
      media.music = music;
      text = { inherit editors; };
    };
  declined_editor_player = flavor_player {
    media.music = music // {
      player = music.player // {
        adapters.ncmpcpp.editor = false;
      };
    };
    text.editors = terminal_editors;
  };
  editor_settings = text: {
    external = setting_value "external_editor" text;
    console = setting_value "use_console_editor" text;
  };
  terminal_text = configuration_text {
    editor = {
      external = "nvim";
      console = "yes";
    };
  };
  window_text = configuration_text {
    editor = {
      external = "code";
      console = "no";
    };
  };
  undecided_text = configuration_text { };
  terminal_editors = {
    adapter = [ "neovim" ];
    default_editor = "neovim";
  };
  window_editors = {
    adapter = [ "vscode" ];
    default_editor = "vscode";
  };
  undecided_editors.adapter = [
    "neovim"
    "vscode"
  ];
  error_variant = stated_error: stated_error.variant;
  dependency_error = stated_error: {
    inherit (stated_error) variant path;
  };
  player_path = user: [
    "preferences"
    user
    "flavors"
    "console"
    "applications"
    "media"
    "music"
    "player"
    "adapters"
    "ncmpcpp"
    "servers"
  ];
  settings_errors =
    value:
    map error_variant (
      type.errors {
        type = ncmpcpp.settings;
        inherit value;
      }
    );
in
[
  {
    name = "a flavor with ncmpcpp as the player of music beside mpd assembles";
    outcome = player.errors;
    expectation = [ ];
  }
  {
    name = "ncmpcpp fills the home of its user and nothing else";
    outcome = attrNames player.realization;
    expectation = [ "home" ];
  }
  {
    name = "ncmpcpp installs itself and mpc for its user";
    outcome = program_names homes;
    expectation = [
      "ncmpcpp"
      "mpc"
    ];
  }
  {
    name = "ncmpcpp without bindings writes its configuration alone in the home";
    outcome = entry_paths "files" homes;
    expectation = [ ".config/ncmpcpp/config" ];
  }
  {
    name = "the source of its visualizer is the data source of the visualizer of ncmpcpp";
    outcome = configuration_source visualizer_player;
    expectation = text_source (configuration_text { } + visualizer_text);
  }
  {
    name =
      "ncmpcpp leaves its display, its server and its visualizer to itself and has no bindings"
      + " by default";
    outcome = {
      inherit (filled_settings) display server bindings;
      inherit (filled_settings.visualizer) kind;
    };
    expectation = {
      display = {
        browser = null;
        playlist = null;
        startup_screen = null;
        volume_level = null;
      };
      server = {
        connection_timeout = null;
        crossfade = null;
      };
      kind = null;
      bindings = [ ];
    };
  }
  {
    name = "declared settings and bindings reach the files of ncmpcpp";
    outcome = {
      paths = entry_paths "files" declared_player.realization.home;
      configuration = configuration_source declared_player;
      bindings = file_source ".config/ncmpcpp/bindings" declared_player.realization.home;
    };
    expectation = {
      paths = [
        ".config/ncmpcpp/config"
        ".config/ncmpcpp/bindings"
      ];
      configuration = text_source (
        configuration_text { }
        + "startup_screen=media_library\nvisualizer_type=spectrum\n"
      );
      bindings = "${writeText "bindings" ''
        def_key "l"
          enter_directory
        def_key "l"
          run_action
          play_item
      ''}";
    };
  }
  {
    name =
      "booleans, nouns and durations become the words and seconds of ncmpcpp in the order of"
      + " its options";
    outcome = configuration_source (flavor_player {
      media.music = music // {
        player = music.player // {
          adapters.ncmpcpp = {
            display = {
              browser = "list";
              volume_level = false;
            };
            current_item.inactive_column.prefix = "x";
            media_library.date_separation = false;
            sorting.leading_article_omission = true;
            server.crossfade.milliseconds = 5000;
            visualizer.kind = "filled_wave";
          };
        };
      };
    });
    expectation = text_source (
      configuration_text { }
      + "browser_display_mode=classic\n"
      + "current_item_inactive_column_prefix=x\n"
      + "display_volume_level=no\n"
      + "ignore_leading_the=yes\n"
      + "media_library_albums_split_by_date=no\n"
      + "mpd_crossfade_time=5\n"
      + "visualizer_type=wave_filled\n"
    );
  }
  {
    name = "ncmpcpp without a server is an error for every user";
    outcome = map dependency_error lonely_player.errors;
    expectation = [
      {
        variant = "type_mismatch";
        path = player_path "alice";
      }
      {
        variant = "type_mismatch";
        path = player_path "bob";
      }
    ];
  }
  {
    name = "the library of the server is the music directory of ncmpcpp";
    outcome = {
      source = configuration_source (library_player "Tunes");
      directory = setting_value "mpd_music_dir" library_text;
    };
    expectation = {
      source = text_source library_text;
      directory = "\"~/Tunes\"";
    };
  }
  {
    name = "ncmpcpp beside a default editor of text assembles";
    outcome = (editor_player terminal_editors).errors;
    expectation = [ ];
  }
  {
    name = "the default editor of the terminal is the console editor of ncmpcpp";
    outcome = {
      source = configuration_source (editor_player terminal_editors);
      settings = editor_settings terminal_text;
    };
    expectation = {
      source = text_source terminal_text;
      settings = {
        external = "nvim";
        console = "yes";
      };
    };
  }
  {
    name = "the default editor in a window is no console editor of ncmpcpp";
    outcome = {
      source = configuration_source (editor_player window_editors);
      inherit (editor_settings window_text) console;
    };
    expectation = {
      source = text_source window_text;
      console = "no";
    };
  }
  {
    name = "editors without a default leave ncmpcpp without an external editor";
    outcome = {
      source = configuration_source (editor_player undecided_editors);
      settings = editor_settings undecided_text;
    };
    expectation = {
      source = text_source undecided_text;
      settings = {
        external = null;
        console = null;
      };
    };
  }
  {
    name = "an absence of the editor at ncmpcpp leaves it without an external editor";
    outcome = configuration_source declined_editor_player;
    expectation = text_source undecided_text;
  }
  {
    name = "the package of ncmpcpp is a derivation, never a text";
    outcome = settings_errors { package = "ncmpcpp"; };
    expectation = [ "type_mismatch" ];
  }
]
