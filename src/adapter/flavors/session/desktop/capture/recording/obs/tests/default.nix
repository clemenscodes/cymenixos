{ cymenixos, platform, ... }:
let
  inherit (builtins)
    baseNameOf
    elem
    filter
    head
    match
    readFile
    replaceStrings
    ;
  inherit (cymenixos.packages) writeText;
  inherit (cymenixos)
    contribution
    filling
    type
    ;
  fixture = import ../../../../../../tests/fixture {
    inherit cymenixos platform;
  };
  obs =
    cymenixos.tree.nodes."flavors/session/desktop/capture/recording".adapters.obs;
  required_settings = {
    websocket.password_file = "/run/secrets/obs";
  };
  recording = adapter_settings: {
    adapter = "hyprland";
    capture.recording = {
      adapter = [ "obs" ];
      adapters.obs = required_settings // adapter_settings;
    };
  };
  recorder_instance =
    desktop: extension:
    fixture.instance {
      scope = "session";
      key = "desktop.capture.recording.adapters.obs";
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
  inherit (fixture) program_name second_capture;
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
  profile_source =
    assembly:
    let
      files = contribution.values [ "files" ] assembly.contributions;
      profile_presence = file: file.path == basic_path;
    in
    (head (filter profile_presence files)).source;
  profile_template = readFile ../foreign_code/basic.ini;
  profile_text =
    {
      directory,
      stream_encoder ? "obs_x264",
    }:
    replaceStrings
      [
        "@recording_directory@"
        "@recording_encoder@"
        "@stream_encoder@"
      ]
      [
        directory
        "obs_x264"
        stream_encoder
      ]
      profile_template;
  expected_profile_source =
    profile: "${writeText "basic.ini" (profile_text profile)}";
  profile_value =
    name: profile:
    second_capture (match "(.*\n)?${name}=([^\n]*)\n.*" (profile_text profile));
  stream_profile = {
    directory = "/home/alice/Videos";
    stream_encoder = "obs_nvenc_h264_tex";
  };
  default_profile.directory = "/home/alice/Videos";
  clip_profile.directory = "/home/alice/Clips";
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
      "wrapped-obs-studio"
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
    outcome = {
      source = profile_source (
        recorder (videos {
          encoders.stream = "obs_nvenc_h264_tex";
        })
      );
      encoder = profile_value "Encoder" stream_profile;
    };
    expectation = {
      source = expected_profile_source stream_profile;
      encoder = "obs_nvenc_h264_tex";
    };
  }
  {
    name = "the place videos of the directories of the person receives the recordings";
    outcome = {
      default_directory = profile_source (recorder (videos { }));
      own_directory = profile_source (recorder_instance (videos { }) clips);
      default_path = profile_value "RecFilePath" default_profile;
      own_path = profile_value "RecFilePath" clip_profile;
    };
    expectation = {
      default_directory = expected_profile_source default_profile;
      own_directory = expected_profile_source clip_profile;
      default_path = "/home/alice/Videos";
      own_path = "/home/alice/Clips";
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
