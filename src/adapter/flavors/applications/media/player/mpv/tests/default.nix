{ cymenixos, platform }:
let
  inherit (cymenixos) type;
  inherit (builtins) length match readFile;
  fixture = import ../../../../../tests/fixture { inherit cymenixos platform; };
  inherit (fixture)
    instance
    program_names
    entry_paths
    file_source
    ;
  mpv = cymenixos.tree.nodes."flavors/applications/media/player".adapters.mpv;
  player = instance {
    applications.media.player.adapter = "mpv";
    key = "media.player";
  };
  inherit (player) contributions;
  inherit (player.interface) application;
  key = "media.player";
  theme_flavor.appearance.theme.adapter = "catppuccin";
  themed_player = instance {
    applications.media.player.adapter = "mpv";
    flavor = theme_flavor;
    inherit key;
  };
  exception.theme.palette.background = "#102030";
  excepted_player = instance {
    applications.media.player = {
      adapter = "mpv";
      appearance = exception;
    };
    flavor = theme_flavor;
    inherit key;
  };
  themeless_player = instance {
    applications.media.player = {
      adapter = "mpv";
      appearance = exception;
    };
    inherit key;
  };
  preferred_player = instance {
    applications.media.player.adapter = "mpv";
    flavor = theme_flavor;
    alice.applications.media.player.appearance = exception;
    inherit key;
  };
  configuration_path = ".config/mpv/mpv.conf";
  background_color =
    stated_player:
    match "background-color='([^']*)'\n.*" (
      readFile (file_source configuration_path stated_player.contributions)
    );
  receiver_path = record: record.receiver_path;
  settings_errors =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = mpv.settings;
        inherit value;
      }
    );
in
[
  {
    name = "a flavor with mpv as the player of media assembles";
    outcome = player.errors;
    expectation = [ ];
  }
  {
    name = "mpv fills the home of its user and nothing else";
    outcome = map receiver_path player.records;
    expectation = [ [ "preferences" ] ];
  }
  {
    name = "mpv installs its program with its scripts for its user";
    outcome = program_names contributions;
    expectation = [ "mpv-with-scripts" ];
  }
  {
    name = "mpv places its keys and its script of audio tracks alone";
    outcome = entry_paths "files" contributions;
    expectation = [
      ".config/mpv/input.conf"
      ".config/mpv/scripts/merge-audio-tracks.lua"
    ];
  }
  {
    name = "a flavor with a theme of the appearance beside mpv assembles";
    outcome = themed_player.errors;
    expectation = [ ];
  }
  {
    name = "the theme adds the configuration of the colors of mpv";
    outcome = entry_paths "files" themed_player.contributions;
    expectation = [
      ".config/mpv/mpv.conf"
      ".config/mpv/input.conf"
      ".config/mpv/scripts/merge-audio-tracks.lua"
    ];
  }
  {
    name = "the background of the palette is the background of mpv";
    outcome = background_color themed_player;
    expectation = [ "#24273a" ];
  }
  {
    name = "an exception at the player wins over the palette of the theme";
    outcome = background_color excepted_player;
    expectation = [ "#102030" ];
  }
  {
    name = "alice states the exception in her preferences";
    outcome = background_color preferred_player;
    expectation = [ "#102030" ];
  }
  {
    name = "an exception without a theme of the flavor is an error of its concern";
    outcome = map (stated_error: stated_error.variant) themeless_player.errors;
    expectation = [
      "concern_absence"
      "concern_absence"
    ];
  }
  {
    name = "mpv starts from its desktop entry and opens sixteen types of video";
    outcome = {
      inherit (application) command desktop_entry;
      count = length application.media_types;
    };
    expectation = {
      command = "mpv";
      desktop_entry = "mpv.desktop";
      count = 16;
    };
  }
  {
    name = "the package of mpv is a derivation, never a text";
    outcome = settings_errors { package = "mpv"; };
    expectation = [ "type_mismatch" ];
  }
]
