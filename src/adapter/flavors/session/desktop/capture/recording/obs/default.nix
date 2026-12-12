{ cymenixos, ... }:
let
  inherit (builtins)
    concatStringsSep
    readFile
    replaceStrings
    toJSON
    ;
  inherit (packages.gst_all_1)
    gstreamer
    gst-plugins-base
    gst-plugins-good
    gst-plugins-bad
    gst-plugins-ugly
    gst-libav
    ;
  inherit (packages)
    coreutils
    gnugrep
    jq
    lib
    nv-codec-headers-12
    obs-cmd
    obs-studio-plugins
    procps
    writeShellApplication
    writeText
    ;
  inherit (lib) getExe;
  inherit (cymenixos.process) program_step;
  inherit (cymenixos)
    account_home
    adapter
    contribution
    packages
    ports
    structure
    type
    ;
  inherit (structure) field;
  inherit (ports.flavors.session) desktop;
  stream_encoders = [
    "obs_nvenc_h264_tex"
    "obs_nvenc_hevc_tex"
    "obs_nvenc_av1_tex"
    "hevc_ffmpeg_vaapi"
    "obs_x264"
  ];
  file_encoders = [
    "obs_nvenc_hevc_tex"
    "obs_nvenc_av1_tex"
    "obs_nvenc_h264_tex"
    "hevc_ffmpeg_vaapi"
    "av1_ffmpeg_vaapi"
    "obs_x264"
    "ffmpeg_svt_av1"
  ];
  plugin_names = [
    "obs-vkcapture"
    "wlrobs"
    "looking-glass-obs"
    "droidcam-obs"
    "obs-pipewire-audio-capture"
    "waveform"
    "obs-noise"
    "obs-scale-to-sound"
    "obs-gstreamer"
    "obs-vaapi"
    "obs-multi-rtmp"
    "obs-aitum-multistream"
    "obs-source-record"
    "obs-teleport"
    "advanced-scene-switcher"
    "obs-move-transition"
    "obs-transition-table"
    "obs-scene-as-transition"
    "obs-source-switcher"
    "obs-source-clone"
    "obs-shaderfilter"
    "obs-composite-blur"
    "obs-backgroundremoval"
    "obs-advanced-masks"
    "obs-freeze-filter"
    "obs-rgb-levels"
    "obs-stroke-glow-shadow"
    "obs-3d-effect"
    "obs-retro-effects"
    "obs-vintage-filter"
    "obs-mute-filter"
    "obs-gradient-source"
    "obs-replay-source"
    "obs-text-pthread"
    "obs-dir-watch-media"
    "obs-media-controls"
    "input-overlay"
    "obs-tuna"
    "obs-plugin-countdown"
  ];
  websocket_command_names = [
    "obs-cmd"
    "obs-record-toggle"
    "obs-stream-toggle"
    "obs-replay-save"
    "obs-replay-toggle"
    "obs-vcam-toggle"
    "obs-status"
  ];
  programs_directory = ./foreign_code/programs;
  program_text = name: readFile (programs_directory + "/${name}.sh");
  profile_directory = ".config/obs-studio/basic/profiles/Default";
  file_encoder_file = writeText "recordEncoder.json" (toJSON {
    rate_control = "CQP";
    preset = "p4";
    multipass = "fullres";
    cqp = 20;
    lookahead = true;
    adaptive_quantization = true;
    bf = 0;
  });
  stream_encoder_file = writeText "streamEncoder.json" (toJSON {
    rate_control = "CBR";
    bitrate = 6000;
  });
  websocket_path = ".config/obs-studio/plugin_config/obs-websocket/config.json";
  websocket_fields = concatStringsSep ", " [
    "alerts_enabled: false"
    "server_enabled: true"
    "server_port: 4455"
    "server_password: ($password | rtrimstr(\"\\n\"))"
  ];
  websocket_filter = writeText "obs-websocket.jq" "{${websocket_fields}}\n";
  websocket_program = writeShellApplication {
    name = "obs-websocket-configuration";
    runtimeInputs = [
      coreutils
      jq
    ];
    text = ''
      password_file="$1"
      configuration="$HOME/${websocket_path}"
      replacement="$configuration.replacement"
      mkdir --parents "$(dirname "$configuration")"
      umask 0077
      jq --null-input --rawfile password "$password_file" \
        --from-file "${websocket_filter}" > "$replacement"
      mv --force "$replacement" "$configuration"
    '';
  };
  launcher = writeShellApplication {
    name = "obs-launch";
    text = program_text "obs-launch";
  };
  script_text =
    name:
    replaceStrings
      [ "@stop_obs@" "@obs_launch@" ]
      [
        (program_text "stop-obs")
        (getExe launcher)
      ]
      (program_text name);
  control_program =
    name: tool:
    writeShellApplication {
      inherit name;
      runtimeInputs = [
        jq
        obs-cmd
        procps
        tool
      ];
      text = script_text name;
    };
  studio_toggle = control_program "obs-toggle" coreutils;
  opening_program = control_program "obs-ensure-open" gnugrep;
  closing_program = control_program "obs-ensure-closed" coreutils;
  websocket_text = program_text "websocket";
  websocket_command =
    name:
    writeShellApplication {
      inherit name;
      runtimeInputs = [
        jq
        obs-cmd
        gnugrep
      ];
      text = websocket_text + program_text name;
    };
  websocket_commands = map websocket_command websocket_command_names;
  configuration_reset = writeShellApplication {
    name = "obs-reset-config";
    text = program_text "obs-reset-config";
  };
  desktop_entry_name = "com.obsproject.Studio.desktop";
  desktop_entry = writeText desktop_entry_name (
    replaceStrings [ "@obs_toggle@" ] [ (getExe studio_toggle) ] (
      readFile ./foreign_code/com.obsproject.Studio.desktop
    )
  );
  desktop_binding = modifiers: key: command: {
    chord = { inherit modifiers key; };
    inherit command;
  };
  control_binding = desktop_binding [
    "SUPER"
    "CTRL"
  ];
  key_bindings = [
    (desktop_binding [ "SUPER" ] "O" (getExe studio_toggle))
    (control_binding "O" "obs-record-toggle")
    (control_binding "T" "obs-stream-toggle")
    (control_binding "B" "obs-replay-toggle")
    (control_binding "S" "obs-replay-save")
    (control_binding "V" "obs-vcam-toggle")
  ];
  plugin = plugin_name: obs-studio-plugins.${plugin_name};
  plugins = map plugin plugin_names;
  default_encoder = "obs_x264";
  encoder_field =
    names: field (type.enumeration names) { default = default_encoder; };
  encoders = structure "obs encoders" {
    stream = encoder_field stream_encoders;
    file = encoder_field file_encoders;
  };
  websocket = structure "obs websocket" {
    password_file = field type.text { };
  };
  cuda_studio = packages.obs-studio.override { cudaSupport = true; };
  gstreamer_plugins = [
    gstreamer
    gst-plugins-base
    gst-plugins-good
    gst-plugins-bad
    gst-plugins-ugly
    gst-libav
  ];
  profile_file = name: source: {
    path = "${profile_directory}/${name}";
    inherit source;
  };
  profile_template = readFile ./foreign_code/basic.ini;
  profile_placeholders = [
    "@recording_directory@"
    "@recording_encoder@"
    "@stream_encoder@"
  ];
  programs = [
    launcher
  ]
  ++ gstreamer_plugins
  ++ [
    nv-codec-headers-12
    studio_toggle
    opening_program
    closing_program
  ]
  ++ websocket_commands
  ++ [ configuration_reset ];
  persistence.directories = [
    ".config/obs-studio"
    ".local/share/flatpak/db"
  ];
in
adapter {
  port = desktop.capture.recording;
  name = "obs";
  receivers = [
    desktop
    ports.preferences
  ];
  settings = structure "obs" {
    package = field type.derivation { default = cuda_studio; };
    encoders = field encoders { default = { }; };
    websocket = field websocket { };
  };
  implementation =
    {
      settings,
      dependencies,
      entries,
      ...
    }:
    let
      home = account_home entries.user;
      directory = "${home}/${dependencies.directories.paths.videos}";
      studio = packages.wrapOBS.override { obs-studio = settings.package; } {
        inherit plugins;
      };
      profile_text = replaceStrings profile_placeholders [
        directory
        settings.encoders.file
        settings.encoders.stream
      ] profile_template;
      basic_file = writeText "basic.ini" profile_text;
      files = [
        (profile_file "basic.ini" "${basic_file}")
        (profile_file "recordEncoder.json" "${file_encoder_file}")
        (profile_file "streamEncoder.json" "${stream_encoder_file}")
        {
          path = ".local/share/applications/${desktop_entry_name}";
          source = "${desktop_entry}";
        }
      ];
      directories = [ { path = ".config/obs-studio/basic/scenes"; } ];
      directory_step =
        program_step "recording_directory" "${coreutils}/bin/mkdir"
          [
            "--parents"
            directory
          ]
          [ ];
      websocket_step =
        program_step "obs_websocket_configuration" (getExe websocket_program)
          [ settings.websocket.password_file ]
          [ ];
      activation.steps = [
        directory_step
        websocket_step
      ];
    in
    {
      interface = {
        command = getExe studio_toggle;
        desktop_entry = desktop_entry_name;
        media_types = [ ];
      };
      contributions = [
        (contribution desktop { inherit key_bindings; })
        (contribution ports.preferences {
          programs = [ studio ] ++ programs;
          inherit
            files
            directories
            activation
            persistence
            ;
        })
      ];
    };
}
