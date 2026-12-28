{ cymenixos, ... }:
let
  obs =
    cymenixos.tree.nodes."flavors/session/desktop/capture/recording".adapters.obs;
  inherit (builtins) removeAttrs;
  inherit (cymenixos)
    filling
    type
    ;
  inherit (cymenixos.tree.ports.flavors.session.desktop.capture) recording;
  marker_name = marker: marker.name;
  errors =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = recording.settings;
        inherit value;
      }
    );
  appearance_settings = filling {
    type = recording.settings;
    value = { };
  };
  inherit (recording.dependencies) theme fonts;
in
[
  {
    name = "a recorder reads the theme and the text font where the flavor has them";
    outcome = {
      theme = {
        inherit (theme) variant;
        inherit (theme.element.port) key;
      };
      font = {
        inherit (fonts.text) variant;
        inherit (fonts.text.element.port) key;
      };
    };
    expectation = {
      theme = {
        variant = "option";
        key = "flavors.(flavor).appearance.theme";
      };
      font = {
        variant = "option";
        key = "flavors.(flavor).appearance.fonts.text";
      };
    };
  }
  {
    name = "a recorder may decline the theme and the text font of the flavor";
    outcome = errors {
      appearance = {
        theme = null;
        fonts.text = null;
      };
    };
    expectation = [ ];
  }
  {
    name = "a flavor may leave out the recorders";
    outcome = recording.adapters.name;
    expectation = "list";
  }
  {
    name = "a change of the adapter of a recorder needs an activation";
    outcome = recording.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "a recorder is a role of an account";
    outcome = map marker_name recording.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "a flavor selects its recorders side by side as a list of adapters";
    outcome = {
      cardinality = recording.adapters.name;
      inherit (recording) entry;
    };
    expectation = {
      cardinality = "list";
      entry = null;
    };
  }
  {
    name = "a recorder binds no chord, retains every choice of its program and starts nothing";
    outcome = removeAttrs appearance_settings [ "appearance" ];
    expectation = {
      chords = {
        application = null;
        recording = null;
        streaming = null;
        replay = {
          buffer = null;
          preservation = null;
        };
        camera = null;
      };
      video = {
        rate = null;
        resolution = {
          base = null;
          output = null;
        };
      };
      file.container = null;
      replay = null;
      start.outputs = [ ];
    };
  }
  {
    name = "the chords, the video, the container, the replay and the start of a recorder conform";
    outcome = errors {
      chords = {
        application = {
          modifiers = [ "SUPER" ];
          key = "O";
        };
        replay.preservation = {
          modifiers = [
            "SUPER"
            "CTRL"
          ];
          key = "S";
        };
      };
      video = {
        rate = 60;
        resolution.base = {
          width = 1920;
          height = 1080;
        };
      };
      file.container = "mkv";
      replay.duration.milliseconds = 30000;
      start.outputs = [
        "recording"
        "replay_buffer"
      ];
    };
    expectation = [ ];
  }
  {
    name = "a container and an output that no recorder knows are no settings";
    outcome = errors {
      file.container = "avi";
      start.outputs = [ "screenshot" ];
    };
    expectation = [
      "type_mismatch"
      "type_mismatch"
    ];
  }
  {
    name = "a recorder states no directory of its own";
    outcome = errors { directory = "/home/alice/Videos"; };
    expectation = [ "field_excess" ];
  }
  {
    name = "obs requires the directories of the account, which the port leaves optional";
    outcome = {
      inherit (obs.dependencies.directories) variant;
      inherit (obs.dependencies.directories.port) key;
    };
    expectation = {
      variant = "adapter";
      key = "flavors.(flavor).applications.files.directories";
    };
  }
  {
    name =
      "the interface of a recorder is the interface of an application and the key bindings it"
      + " offers the desktop";
    outcome = builtins.attrNames recording.interface.fields;
    expectation = [
      "command"
      "key_bindings"
      "media_types"
    ];
  }
]
