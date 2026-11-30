{ core, platform }:
let
  inherit (builtins) match readFile;
  inherit (core.module_system) type;
  fixture = import ../../../../../../tests/fixture { inherit core platform; };
  inherit (fixture)
    instance
    program_names
    entry_paths
    file_source
    ;
  player_node = platform.tree.nodes."flavors/applications/media/music/player";
  ncmpcpp = player_node.adapters.ncmpcpp;
  key = "media.music.player";
  music = {
    server.adapter = "mpd";
    player.adapter = "ncmpcpp";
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
  inherit (player) contributions;
  lonely_player = flavor_player { media.music.player.adapter = "ncmpcpp"; };
  library_player =
    directory:
    flavor_player {
      media.music = music;
      files.directories = directories // {
        places.music = directory;
      };
    };
  configuration_path = ".config/ncmpcpp/config";
  setting_value =
    name: stated_player:
    let
      text = readFile (file_source configuration_path stated_player.contributions);
    in
    match "(.*\n)?${name}=([^\n]*)\n.*" text;
  library_directory =
    directory: setting_value "mpd_music_dir" (library_player directory);
  editor_player =
    editors:
    flavor_player {
      media.music = music;
      text = { inherit editors; };
    };
  editor_settings = stated_player: {
    external = setting_value "external_editor" stated_player;
    console = setting_value "use_console_editor" stated_player;
  };
  terminal_editors = {
    default_editor = "daily_editor";
    daily_editor.adapter = "neovim";
  };
  window_editors = {
    default_editor = "daily_editor";
    daily_editor.adapter = "vscode";
  };
  undecided_editors = {
    daily_editor.adapter = "neovim";
  };
  receiver_path = record: record.receiver_path;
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
    outcome = map receiver_path player.records;
    expectation = [ [ "preferences" ] ];
  }
  {
    name = "ncmpcpp installs itself and mpc for its user";
    outcome = program_names contributions;
    expectation = [
      "ncmpcpp"
      "mpc"
    ];
  }
  {
    name = "ncmpcpp places its configuration and its bindings in the home";
    outcome = entry_paths "files" contributions;
    expectation = [
      ".config/ncmpcpp/config"
      ".config/ncmpcpp/bindings"
    ];
  }
  {
    name = "ncmpcpp without a server is an error for every user";
    outcome = map dependency_error lonely_player.errors;
    expectation = [
      {
        variant = "dependency_absence";
        path = player_path "alice";
      }
      {
        variant = "dependency_absence";
        path = player_path "bob";
      }
    ];
  }
  {
    name = "the library of the server is the music directory of ncmpcpp";
    outcome = library_directory "Tunes";
    expectation = [
      null
      "\"~/Tunes\""
    ];
  }
  {
    name = "ncmpcpp beside a default editor of text assembles";
    outcome = (editor_player terminal_editors).errors;
    expectation = [ ];
  }
  {
    name = "the default editor of the terminal is the console editor of ncmpcpp";
    outcome = editor_settings (editor_player terminal_editors);
    expectation = {
      external = [
        null
        "nvim"
      ];
      console = [
        null
        "yes"
      ];
    };
  }
  {
    name = "the default editor in a window is no console editor of ncmpcpp";
    outcome = (editor_settings (editor_player window_editors)).console;
    expectation = [
      null
      "no"
    ];
  }
  {
    name = "editors without a default leave ncmpcpp without an external editor";
    outcome = editor_settings (editor_player undecided_editors);
    expectation = {
      external = null;
      console = null;
    };
  }
  {
    name = "the package of ncmpcpp is a derivation, never a text";
    outcome = settings_errors { package = "ncmpcpp"; };
    expectation = [ "type_mismatch" ];
  }
]
