{
  cymenixos,
  fixture,
  ...
}:
let
  inherit (builtins)
    baseNameOf
    concatStringsSep
    elem
    filter
    head
    match
    replaceStrings
    toJSON
    ;
  inherit (cymenixos.packages) lib writeText;
  inherit (lib) last;
  inherit (cymenixos)
    filling
    type
    ;
  offered_values =
    stated_instance:
    let
      inherit (stated_instance) realization;
      channel_values =
        channel: structure:
        map (
          value:
          cymenixos.filling {
            type = structure;
            inherit value;
          }
        ) (realization.${channel} or [ ]);
    in
    [ stated_instance.interface ]
    ++ channel_values "desktop" cymenixos.linux.structures.channels.desktop
    ++ channel_values "home" cymenixos.linux.structures.channels.home;
  obs =
    cymenixos.tree.nodes."flavors/session/desktop/capture/recording".adapters.obs;
  required_settings = {
    websocket.password = fixture.secret;
  };
  recording = recording_settings: adapter_settings: {
    adapter = "hyprland";
    capture.recording = {
      adapter = [ "obs" ];
      adapters.obs = required_settings // adapter_settings;
    }
    // recording_settings;
  };
  recorder_instance =
    desktop: extension:
    fixture.instance {
      scope = "session";
      key = "desktop.capture.recording.adapters.obs";
      flavor = fixture.desktop_flavor desktop // extension;
    };
  recorder = desktop: recorder_instance desktop { };
  videos = recording { };
  clips.applications.files.directories = {
    adapter = "xdg_user_dirs";
    locations.videos = "Clips";
  };
  plain_recorder = recorder (videos { });
  values =
    desktop: path:
    cymenixos.linux.field_values path (offered_values (recorder desktop));
  plain_values = values (videos { });
  entry_path = entry: entry.path;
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
  theme.appearance.theme.adapter = "catppuccin";
  text_font.appearance.fonts.text.adapter = "iosevka_nerd_font";
  themed_extension.appearance = theme.appearance // text_font.appearance;
  theme_path = ".config/obs-studio/themes/cymenixos.ovt";
  appearance_path = "preferences.alice.flavors.console.appearance";
  appearance_interface =
    name: extension:
    (fixture.machine {
      flavor = fixture.desktop_flavor (videos { }) // extension;
    }).outcome.interfaces."${appearance_path}.${name}" or null;
  text_obs = import ../. {
    cymenixos = cymenixos // {
      packages = cymenixos.packages // {
        writeText = _: text: text;
      };
    };
  };
  recording_node =
    cymenixos.tree.nodes."flavors/session/desktop/capture/recording";
  theme_text =
    extension: recording_settings:
    let
      outcome = text_obs.implementation {
        node = filling {
          type = recording_node.port.settings;
          value = recording_settings;
        };
        settings = filled_settings;
        dependencies = {
          directories.paths.videos = "Videos";
          theme = appearance_interface "theme" extension;
          fonts.text = appearance_interface "fonts.text" extension;
        };
        entries.user = "alice";
      };
      files = cymenixos.linux.field_values [
        "files"
      ] outcome.interface.realization.home;
      theme_presence = file: file.path == theme_path;
    in
    (head (filter theme_presence files)).source;
  themed_values =
    extension: path:
    cymenixos.linux.field_values path (
      offered_values (recorder_instance (videos { }) extension)
    );
  theme_invocation_arguments =
    invocations: map argument_text (last invocations).arguments;
  accent_exception.appearance.theme.palette.accent = "#102030";
  appearance_absence.appearance = {
    theme = null;
    fonts.text = null;
  };
  argument_text = argument: argument.text;
  invocation_arguments = invocation: map argument_text invocation.arguments;
  websocket_path = ".config/obs-studio/plugin_config/obs-websocket/config.json";
  file_source =
    name: assembly:
    let
      files = cymenixos.linux.field_values [ "files" ] (offered_values assembly);
      name_presence = file: baseNameOf file.path == name;
    in
    (head (filter name_presence files)).source;
  profile_source = file_source "basic.ini";
  program_text =
    desktop: name:
    let
      programs = values desktop [ "programs" ];
      name_presence = program: program.name == name;
    in
    (head (filter name_presence programs)).text;
  text_presence = pattern: text: match ".*${pattern}.*" text != null;
  launch_line =
    desktop:
    head (match ".*\n(exec obs [^\n]*)\n.*" (program_text desktop "obs-launch"));
  binding_summary = binding: {
    inherit (binding.chord) modifiers key;
    command = baseNameOf binding.command;
  };
  chord = modifiers: key: { inherit modifiers key; };
  control_chord = chord [
    "SUPER"
    "CTRL"
  ];
  chords = {
    application = chord [ "SUPER" ] "O";
    recording = control_chord "O";
    streaming = control_chord "T";
    replay = {
      buffer = control_chord "B";
      preservation = control_chord "S";
    };
    camera = control_chord "V";
  };
  declared_recording = {
    inherit chords;
    video = {
      rate = 60;
      resolution = {
        base = {
          width = 1920;
          height = 1080;
        };
        output = {
          width = 1920;
          height = 1080;
        };
      };
    };
    file.container = "mkv";
    replay.duration.milliseconds = 30000;
    start.outputs = [
      "replay_buffer"
      "recording"
    ];
  };
  declared_obs = {
    profile = "Default";
    window = false;
    patience.milliseconds = 30000;
    encoders = {
      stream = "hevc_ffmpeg_vaapi";
      file = "av1_ffmpeg_vaapi";
      parameters = {
        file = {
          rate_control = "CQP";
          preset = "p4";
          multipass = "fullres";
          quantization = 20;
          lookahead = true;
          adaptive_quantization = true;
          bidirectional_frames = 0;
        };
        stream = {
          rate_control = "CBR";
          bitrate = 6000;
        };
      };
    };
    video = {
      color = {
        format = "NV12";
        space = "709";
        range = "Full";
        levels = {
          standard_white = 300;
          high_range_peak = 1000;
        };
      };
      scaling = "bicubic";
    };
    file.name = "%CCYY-%MM-%DD_%hh-%mm-%ss";
    replay.size.megabytes = 512;
    audio = {
      tracks = [
        {
          name = "Desktop";
          bitrate = 320;
          recording = true;
        }
        {
          name = "Mic";
          bitrate = 320;
        }
      ];
      rate = 48000;
      channels = "Stereo";
    };
    streaming = {
      reconnection = {
        delay.milliseconds = 2000;
        attempts = 25;
      };
      address_family = "IPv4+IPv6";
    };
  };
  declared_desktop = recording declared_recording declared_obs;
  hotkey =
    key:
    toJSON [
      {
        key = "OBS_KEY_${key}";
        modifiers = {
          alt = false;
          command = true;
          control = true;
          shift = false;
        };
      }
    ];
  default_profile = ''
    [AdvOut]
    AudioEncoder=ffmpeg_aac
    Encoder=obs_x264
    RecAudioEncoder=ffmpeg_aac
    RecEncoder=obs_x264
    RecFilePath=/home/alice/Videos

    [General]
    Name=Untitled

    [Output]
    Mode=Advanced

    [SimpleOutput]
    FilePath=/home/alice/Videos
  '';
  clip_profile =
    replaceStrings [ "/home/alice/Videos" ] [ "/home/alice/Clips" ]
      default_profile;
  declared_profile = ''
    [AdvOut]
    AudioEncoder=ffmpeg_aac
    Encoder=hevc_ffmpeg_vaapi
    RecAudioEncoder=ffmpeg_aac
    RecEncoder=av1_ffmpeg_vaapi
    RecFilePath=/home/alice/Videos
    RecFormat2=mkv
    RecRB=true
    RecRBSize=512
    RecRBTime=30
    RecTracks=1
    Track1Bitrate=320
    Track1Name=Desktop
    Track2Bitrate=320
    Track2Name=Mic

    [Audio]
    ChannelSetup=Stereo
    SampleRate=48000

    [General]
    Name=Default

    [Hotkeys]
    OBSBasic.ReplayBuffer.Save=${hotkey "S"}
    OBSBasic.StartRecording=${hotkey "O"}
    OBSBasic.StartReplayBuffer=${hotkey "B"}
    OBSBasic.StartStreaming=${hotkey "T"}
    OBSBasic.StartVirtualCam=${hotkey "V"}
    OBSBasic.StopRecording=${hotkey "O"}
    OBSBasic.StopReplayBuffer=${hotkey "B"}
    OBSBasic.StopStreaming=${hotkey "T"}
    OBSBasic.StopVirtualCam=${hotkey "V"}

    [Output]
    FilenameFormatting=%CCYY-%MM-%DD_%hh-%mm-%ss
    IPFamily=IPv4+IPv6
    MaxRetries=25
    Mode=Advanced
    Reconnect=true
    RetryDelay=2

    [SimpleOutput]
    FilePath=/home/alice/Videos
    RecFormat2=mkv

    [Video]
    BaseCX=1920
    BaseCY=1080
    ColorFormat=NV12
    ColorRange=Full
    ColorSpace=709
    FPSDen=1
    FPSInt=60
    FPSNum=60
    FPSType=1
    HdrNominalPeakLevel=1000
    OutputCX=1920
    OutputCY=1080
    ScaleType=bicubic
    SdrWhiteLevel=300
  '';
  expected_source = name: text: "${writeText name text}";
  encoder_source = name: value: expected_source name (toJSON value);
in
[
  {
    name = "obs writes its profile, its encoders and its desktop entry in the home";
    outcome = map entry_path (plain_values [ "files" ]);
    expectation = [
      ".config/obs-studio/basic/profiles/Untitled/basic.ini"
      ".config/obs-studio/basic/profiles/Untitled/recordEncoder.json"
      ".config/obs-studio/basic/profiles/Untitled/streamEncoder.json"
      ".local/share/applications/com.obsproject.Studio.desktop"
    ];
  }
  {
    name = "obs writes its profile below the declared name of the profile";
    outcome = head (map entry_path (values declared_desktop [ "files" ]));
    expectation = ".config/obs-studio/basic/profiles/Default/basic.ini";
  }
  {
    name = "obs installs its programs and no codec by default";
    outcome = map program_name (plain_values [ "programs" ]);
    expectation = [
      "wrapped-obs-studio"
      "obs-launch"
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
    name = "obs installs the declared codecs beside its programs";
    outcome = elem "gst-libav" (
      map program_name (
        values (videos {
          codecs = [ cymenixos.packages.gst_all_1.gst-libav ];
        }) [ "programs" ]
      )
    );
    expectation = true;
  }
  {
    name = "obs creates the directory of its scenes";
    outcome = map entry_path (plain_values [ "directories" ]);
    expectation = [ ".config/obs-studio/basic/scenes" ];
  }
  {
    name = "obs binds no key by default";
    outcome = plain_values [ "key_bindings" ];
    expectation = [ ];
  }
  {
    name = "obs binds the chords of the port to its toggle and to its outputs";
    outcome = map binding_summary (values declared_desktop [ "key_bindings" ]);
    expectation = [
      (chords.application // { command = "obs-toggle"; })
      (chords.recording // { command = "obs-record-toggle"; })
      (chords.streaming // { command = "obs-stream-toggle"; })
      (chords.replay.buffer // { command = "obs-replay-toggle"; })
      (chords.replay.preservation // { command = "obs-replay-save"; })
      (chords.camera // { command = "obs-vcam-toggle"; })
    ];
  }
  {
    name = "obs retains the defaults of obs, its software encoder and its websocket";
    outcome = {
      inherit (filled_settings)
        profile
        window
        patience
        plugins
        codecs
        ;
      inherit (filled_settings.encoders) stream file audio;
      inherit (filled_settings.websocket) port alerts;
      package = filled_settings.package.pname;
    };
    expectation = {
      profile = "Untitled";
      window = true;
      patience = null;
      plugins = [ ];
      codecs = [ ];
      stream = "obs_x264";
      file = "obs_x264";
      audio = "ffmpeg_aac";
      port = 4455;
      alerts = false;
      package = "obs-studio";
    };
  }
  {
    name = "obs without the secret of the password of its websocket misses a field";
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
    name = "a color format and a channel setup that obs does not know are no settings";
    outcome = settings_errors (
      required_settings
      // {
        video.color.format = "YUY2";
        audio.channels = "9.1";
      }
    );
    expectation = [
      "type_mismatch"
      "type_mismatch"
    ];
  }
  {
    name = "the profile of obs states only its directory and its encoders by default";
    outcome = profile_source plain_recorder;
    expectation = expected_source "basic.ini" default_profile;
  }
  {
    name = "the location videos of the directories of the account receives the recordings";
    outcome = profile_source (recorder_instance (videos { }) clips);
    expectation = expected_source "basic.ini" clip_profile;
  }
  {
    name = "every declared setting of the port and of obs reaches the profile of obs";
    outcome = profile_source (recorder declared_desktop);
    expectation = expected_source "basic.ini" declared_profile;
  }
  {
    name = "the encoders of obs retain the defaults of their encoder by default";
    outcome = {
      file = file_source "recordEncoder.json" plain_recorder;
      stream = file_source "streamEncoder.json" plain_recorder;
    };
    expectation = {
      file = encoder_source "recordEncoder.json" { };
      stream = encoder_source "streamEncoder.json" { };
    };
  }
  {
    name = "the declared parameters of the encoders reach their files";
    outcome = {
      file = file_source "recordEncoder.json" (recorder declared_desktop);
      stream = file_source "streamEncoder.json" (recorder declared_desktop);
    };
    expectation = {
      file = encoder_source "recordEncoder.json" {
        adaptive_quantization = true;
        bf = 0;
        cqp = 20;
        lookahead = true;
        multipass = "fullres";
        preset = "p4";
        rate_control = "CQP";
      };
      stream = encoder_source "streamEncoder.json" {
        bitrate = 6000;
        rate_control = "CBR";
      };
    };
  }
  {
    name = "obs starts in its window without an output by default";
    outcome = launch_line (videos { });
    expectation = concatStringsSep " " [
      "exec obs --profile Untitled --multi --disable-missing-files-check"
      "--disable-updater \"$@\""
    ];
  }
  {
    name = "obs starts in the tray with the declared outputs and the declared profile";
    outcome = launch_line declared_desktop;
    expectation = concatStringsSep " " [
      "exec obs --profile Default --multi --disable-missing-files-check"
      "--disable-updater --minimize-to-tray --startrecording --startreplaybuffer"
      "\"$@\""
    ];
  }
  {
    name = "a running obs starts no output by default and the declared outputs";
    outcome = {
      default_outputs = text_presence "obs-cmd [a-z-]+ start" (
        program_text (videos { }) "obs-ensure-open"
      );
      declared_recording = text_presence "obs-cmd recording start" (
        program_text declared_desktop "obs-ensure-open"
      );
      declared_replay = text_presence "obs-cmd replay start" (
        program_text declared_desktop "obs-ensure-open"
      );
      declared_streaming = text_presence "obs-cmd streaming start" (
        program_text declared_desktop "obs-ensure-open"
      );
    };
    expectation = {
      default_outputs = false;
      declared_recording = true;
      declared_replay = true;
      declared_streaming = false;
    };
  }
  {
    name = "obs waits without a bound by default and for the declared patience";
    outcome = {
      default_patience = text_presence "patience=0\n" (
        program_text (videos { }) "obs-toggle"
      );
      declared_patience = text_presence "patience=30\n" (
        program_text declared_desktop "obs-toggle"
      );
      declared_timeout = text_presence "timeout 30 tail" (
        program_text declared_desktop "obs-ensure-closed"
      );
    };
    expectation = {
      default_patience = true;
      declared_patience = true;
      declared_timeout = true;
    };
  }
  {
    name = "obs offers the password of its websocket as a secret of the account";
    outcome = plain_values [ "secrets" ];
    expectation = [
      {
        name = "obs/websocket_password";
        source = "${fixture.secret}";
        owner = "alice";
        mode = "0400";
        provision_path = null;
      }
    ];
  }
  {
    name = "the password of obs-websocket is no file of the store";
    outcome = elem websocket_path (map entry_path (plain_values [ "files" ]));
    expectation = false;
  }
  {
    name = "an invocation of the activation reads the password of obs-websocket from its secret";
    outcome = map invocation_arguments (plain_values [ "activation" ]);
    expectation = [
      [
        "--parents"
        "/home/alice/Videos"
      ]
      [ "${fixture.published_secret "alice" "obs/websocket_password"}" ]
      [
        "com.cymenixos.Theme"
        "absence"
      ]
    ];
  }
  {
    name = "obs retains its configuration and the permissions of the portal across boots";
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
    name = "obs retains its own theme without a theme and without a font";
    outcome = elem theme_path (map entry_path (plain_values [ "files" ]));
    expectation = false;
  }
  {
    name =
      "obs writes its theme and selects it in an invocation of the activation once the flavor"
      + " has a theme";
    outcome = {
      files = elem theme_path (map entry_path (themed_values theme [ "files" ]));
      activation = map invocation_arguments (themed_values theme [ "activation" ]);
    };
    expectation = {
      files = true;
      activation = [
        [
          "--parents"
          "/home/alice/Videos"
        ]
        [ "${fixture.published_secret "alice" "obs/websocket_password"}" ]
        [
          "com.cymenixos.Theme"
          "presence"
        ]
      ];
    };
  }
  {
    name = "the theme of obs extends Yami with the palette of the theme and the text font";
    outcome =
      let
        text = theme_text themed_extension { };
      in
      {
        parent = text_presence "extends: 'com[.]obsproject[.]Yami';" text;
        accent = text_presence "--primary: #[0-9a-f]{6};" text;
        size = text_presence "--font_base_value: 12;" text;
        family = text_presence "font-family: 'Iosevka Nerd Font';" text;
      };
    expectation = {
      parent = true;
      accent = true;
      size = true;
      family = true;
    };
  }
  {
    name = "an exception of the palette at the node reaches the theme of obs";
    outcome = text_presence "--primary: #102030;" (
      theme_text theme accent_exception
    );
    expectation = true;
  }
  {
    name = "an absence of the theme and the font retains the theme of obs and deselects its own";
    outcome =
      let
        declined = recorder_instance (recording appearance_absence
          { }
        ) themed_extension;
        files = cymenixos.linux.field_values [ "files" ] (offered_values declined);
        invocations = cymenixos.linux.field_values [
          "activation"
        ] (offered_values declined);
      in
      {
        files = elem theme_path (map entry_path files);
        arguments = theme_invocation_arguments invocations;
      };
    expectation = {
      files = false;
      arguments = [
        "com.cymenixos.Theme"
        "absence"
      ];
    };
  }
  {
    name = "an exception of the theme without a theme is an error of the concern";
    outcome =
      map (stated_error: stated_error.variant)
        (recorder (recording accent_exception { })).errors;
    expectation = [
      "concern_absence"
      "concern_absence"
    ];
  }
  {
    name = "the interface of obs names its toggle and its desktop entry";
    outcome = {
      inherit (plain_recorder.interface) media_types;
      inherit (head plain_recorder.realization.applications) desktop_entry;
      command = baseNameOf plain_recorder.interface.command;
    };
    expectation = {
      command = "obs-toggle";
      desktop_entry = "com.obsproject.Studio.desktop";
      media_types = [ ];
    };
  }
]
