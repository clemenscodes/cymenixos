{ core, platform }:
let
  inherit (builtins)
    baseNameOf
    elem
    filter
    head
    match
    readFile
    ;
  inherit (core.module_system) contribution filling type;
  fixture = import ../../../../../../tests/fixture { inherit core platform; };
  obs =
    platform.tree.nodes."flavors/session/desktop/capture/recording".adapters.obs;
  required_settings = {
    websocket.password_file = "/run/secrets/obs";
  };
  recording = adapter_settings: {
    adapter = "hyprland";
    capture.recording = {
      adapter = "obs";
      adapters.obs = required_settings // adapter_settings;
    };
  };
  recorder_instance =
    desktop: extension:
    fixture.instance {
      scope = "session";
      key = "desktop.capture.recording";
      flavor = fixture.desktop_flavor desktop // extension;
    };
  recorder = desktop: recorder_instance desktop { };
  videos = recording;
  clips.applications.files.directories = {
    adapter = "xdg_user_dirs";
    places.videos = "Clips";
  };
  plain_recorder = recorder (videos { });
  values =
    desktop: path: contribution.values path (recorder desktop).contributions;
  plain_values = values (videos { });
  entry_path = entry: entry.path;
  binding_key = binding: binding.chord.key;
  inherit (fixture) program_name;
  settings_errors =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = obs.settings;
        inherit value;
      }
    );
  filled_settings = filling {
    type = obs.settings;
    value = required_settings;
  };
  argument_text = argument: argument.text;
  step_summary = step: {
    inherit (step) name predecessors;
    arguments = map argument_text step.invocation.arguments;
  };
  basic_path = ".config/obs-studio/basic/profiles/Default/basic.ini";
  websocket_path = ".config/obs-studio/plugin_config/obs-websocket/config.json";
  profile_value =
    name: assembly:
    let
      files = contribution.values [ "files" ] assembly.contributions;
      profile_presence = file: file.path == basic_path;
      profile_text = readFile (head (filter profile_presence files)).source;
    in
    match "(.*\n)?${name}=([^\n]*)\n.*" profile_text;
in
[
  {
    name = "obs places its profile, its encoders and its desktop entry in the home";
    outcome = map entry_path (plain_values [ "files" ]);
    expectation = [
      ".config/obs-studio/basic/profiles/Default/basic.ini"
      ".config/obs-studio/basic/profiles/Default/recordEncoder.json"
      ".config/obs-studio/basic/profiles/Default/streamEncoder.json"
      ".local/share/applications/com.obsproject.Studio.desktop"
    ];
  }
  {
    name = "obs installs its programs";
    outcome = map program_name (plain_values [ "programs" ]);
    expectation = [
      "wrapped-obs-studio-32.2.2"
      "obs-launch"
      "gstreamer"
      "gst-plugins-base"
      "gst-plugins-good"
      "gst-plugins-bad"
      "gst-plugins-ugly"
      "gst-libav"
      "nv-codec-headers"
      "obs-toggle"
      "obs-ensure-open"
      "obs-ensure-closed"
      "obs-cmd"
      "obs-record-toggle"
      "obs-stream-toggle"
      "obs-replay-save"
      "obs-replay-toggle"
      "obs-vcam-toggle"
      "obs-status"
      "obs-reset-config"
    ];
  }
  {
    name = "obs creates the directory of its scenes";
    outcome = map entry_path (plain_values [ "directories" ]);
    expectation = [ ".config/obs-studio/basic/scenes" ];
  }
  {
    name = "obs binds the keys of its toggle and of its outputs";
    outcome = map binding_key (plain_values [ "key_bindings" ]);
    expectation = [
      "O"
      "O"
      "T"
      "B"
      "S"
      "V"
    ];
  }
  {
    name = "obs streams and records with the software encoder by default";
    outcome = filled_settings.encoders;
    expectation = {
      stream = "obs_x264";
      file = "obs_x264";
    };
  }
  {
    name = "obs without the file of the password of its websocket misses a field";
    outcome = settings_errors { };
    expectation = [ "field_absence" ];
  }
  {
    name = "an encoder of the stream that obs does not know is no setting";
    outcome = settings_errors (
      required_settings // { encoders.stream = "obs_vp9"; }
    );
    expectation = [ "type_mismatch" ];
  }
  {
    name = "an encoder of the file that obs knows conforms";
    outcome = settings_errors (
      required_settings // { encoders.file = "ffmpeg_svt_av1"; }
    );
    expectation = [ ];
  }
  {
    name = "the encoder of the stream is the encoder of the profile of obs";
    outcome = profile_value "Encoder" (
      recorder (videos {
        encoders.stream = "obs_nvenc_h264_tex";
      })
    );
    expectation = [
      null
      "obs_nvenc_h264_tex"
    ];
  }
  {
    name = "the place videos of the directories of the person receives the recordings";
    outcome = {
      default_directory = profile_value "RecFilePath" (recorder (videos { }));
      own_directory = profile_value "RecFilePath" (
        recorder_instance (videos { }) clips
      );
    };
    expectation = {
      default_directory = [
        null
        "/home/alice/Videos"
      ];
      own_directory = [
        null
        "/home/alice/Clips"
      ];
    };
  }
  {
    name = "the password of obs-websocket is no file of the store";
    outcome = elem websocket_path (map entry_path (plain_values [ "files" ]));
    expectation = false;
  }
  {
    name = "a step of the activation reads the password of obs-websocket from its file";
    outcome = map step_summary (plain_values [
      "activation"
      "steps"
    ]);
    expectation = [
      {
        name = "recording_directory";
        predecessors = [ ];
        arguments = [
          "--parents"
          "/home/alice/Videos"
        ];
      }
      {
        name = "obs_websocket_configuration";
        predecessors = [ ];
        arguments = [ "/run/secrets/obs" ];
      }
    ];
  }
  {
    name = "obs keeps its configuration and the permissions of the portal across boots";
    outcome = plain_values [
      "persistence"
      "directories"
    ];
    expectation = [
      ".config/obs-studio"
      ".local/share/flatpak/db"
    ];
  }
  {
    name = "the interface of obs names its toggle and its desktop entry";
    outcome = {
      inherit (plain_recorder.interface) desktop_entry media_types;
      command = baseNameOf plain_recorder.interface.command;
    };
    expectation = {
      command = "obs-toggle";
      desktop_entry = "com.obsproject.Studio.desktop";
      media_types = [ ];
    };
  }
]
