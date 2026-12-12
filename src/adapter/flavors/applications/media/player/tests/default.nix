{ cymenixos }:
let
  inherit (cymenixos) filling type;
  inherit (builtins) attrNames;
  inherit (cymenixos.tree.ports.flavors.applications.media) player;
  inherit (player.dependencies) theme;
  filled_settings = filling {
    type = player.settings;
    value = { };
  };
  settings_errors =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = player.settings;
        inherit value;
      }
    );
  marker_name = marker: marker.name;
  interface_errors =
    value:
    map (interface_error: interface_error.variant) (
      type.errors {
        type = player.interface;
        inherit value;
      }
    );
  filled_interface = filling {
    type = player.interface;
    value.application.command = "program";
  };
in
[
  {
    name = "the player of media is an option of a flavor";
    outcome = player.presence.name;
    expectation = "option";
  }
  {
    name = "a change of the player of media needs an activation";
    outcome = player.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the player of media is a role of a user";
    outcome = map marker_name player.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "every player of media is one of a list of adapters";
    outcome = player.adapters.name;
    expectation = "list";
  }
  {
    name = "the players of media name no default player by default";
    outcome =
      (filling {
        type = player.settings;
        value = { };
      }).default_player;
    expectation = null;
  }
  {
    name = "the player of media reads the theme of the appearance";
    outcome = {
      dependencies = attrNames player.dependencies;
      inherit (theme) variant;
      port = theme.element.port.key;
    };
    expectation = {
      dependencies = [
        "directories"
        "fonts"
        "region"
        "theme"
      ];
      variant = "option";
      port = "flavors.(flavor).appearance.theme";
    };
  }
  {
    name = "the player of media has no exception of the appearance by default";
    outcome = filled_settings.appearance.theme.mode;
    expectation = null;
  }
  {
    name = "an exception names no file of a theme, since the theme knows no program";
    outcome = settings_errors {
      appearance.theme.files.mpv = "/home/alice/theme.conf";
    };
    expectation = [ "field_excess" ];
  }
  {
    name = "an exception outside its structure is an excess";
    outcome = settings_errors { appearance.wallpaper = "forest"; };
    expectation = [ "field_excess" ];
  }
  {
    name = "the player of media states the command of its program";
    outcome = interface_errors { application.command = "program"; };
    expectation = [ ];
  }
  {
    name = "the player of media without a command misses a field";
    outcome = interface_errors { };
    expectation = [ "field_absence" ];
  }
  {
    name = "the player of media has no entry and no media type by default";
    outcome = {
      inherit (filled_interface.application) desktop_entry media_types;
    };
    expectation = {
      desktop_entry = null;
      media_types = [ ];
    };
  }
  {
    name = "the player of media reads the text font, the directories and the region";
    outcome = {
      font = player.dependencies.fonts.text.element.port.key;
      directories = player.dependencies.directories.element.port.key;
      region = player.dependencies.region.element.port.key;
    };
    expectation = {
      font = "flavors.(flavor).appearance.fonts.text";
      directories = "flavors.(flavor).applications.files.directories";
      region = "flavors.(flavor).region";
    };
  }
  {
    name = "a player keeps screenshots in the collection and follows the region by default";
    outcome = {
      inherit (filled_settings.screenshots) directory;
      inherit (filled_settings) languages;
    };
    expectation = {
      directory = "collection";
      languages = "region";
    };
  }
  {
    name = "a screenshot directory and a source of languages are values the port knows";
    outcome = settings_errors {
      screenshots.directory = "desktop";
      languages = "browser";
    };
    expectation = [
      "type_mismatch"
      "type_mismatch"
    ];
  }
  {
    name = "a player plays one audio track at a time by default";
    outcome = filled_settings.audio.tracks;
    expectation = "selection";
  }
  {
    name = "the playback of audio tracks is a playback the port knows";
    outcome = settings_errors { audio.tracks = "chorus"; };
    expectation = [ "type_mismatch" ];
  }
]
