{ cymenixos, ... }:
let
  inherit (builtins)
    add
    attrNames
    concatLists
    concatStringsSep
    elem
    filter
    foldl'
    listToAttrs
    readFile
    replaceStrings
    substring
    toJSON
    toString
    ;
  inherit (packages)
    coreutils
    gawk
    gnugrep
    jq
    lib
    obs-cmd
    procps
    writeShellApplication
    writeText
    ;
  inherit (lib)
    escapeShellArgs
    filterAttrs
    getExe
    imap0
    mapAttrsToList
    optional
    optionalAttrs
    optionalString
    range
    toUpper
    ;
  inherit (lib.generators) toINI;
  inherit (cymenixos.process) program_step;
  inherit (cymenixos.process.structures) duration;
  inherit (cymenixos)
    account_home
    adapter
    contribution
    packages
    ports
    structure
    type
    ;
  inherit (structure) field list_field option_field;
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
  audio_encoders = [
    "ffmpeg_aac"
    "ffmpeg_opus"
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
  features = type.enumeration [
    "feature_absence"
    "feature_presence"
  ];
  encoder_parameters = structure "obs encoder parameters" {
    rate_control = option_field type.text;
    bitrate = option_field type.integer;
    quantization = option_field type.integer;
    preset = option_field type.text;
    multipass = option_field type.text;
    lookahead = option_field features;
    adaptive_quantization = option_field features;
    bidirectional_frames = option_field type.integer;
  };
  parameters = structure "obs encoders parameters" {
    stream = field encoder_parameters { default = { }; };
    file = field encoder_parameters { default = { }; };
  };
  default_encoder = "obs_x264";
  encoder_field =
    names: field (type.enumeration names) { default = default_encoder; };
  encoders = structure "obs encoders" {
    stream = encoder_field stream_encoders;
    file = encoder_field file_encoders;
    audio = field (type.enumeration audio_encoders) { default = "ffmpeg_aac"; };
    parameters = field parameters { default = { }; };
  };
  alerts = type.enumeration [
    "alert_absence"
    "alert_presence"
  ];
  websocket = structure "obs websocket" {
    password_file = field type.text { };
    port = field type.integer { default = 4455; };
    alerts = field alerts { default = "alert_absence"; };
  };
  color_formats = type.enumeration [
    "NV12"
    "I420"
    "I444"
    "P010"
    "I010"
    "P216"
    "P416"
    "BGRA"
  ];
  color_spaces = type.enumeration [
    "601"
    "709"
    "sRGB"
    "2100PQ"
    "2100HLG"
  ];
  color_ranges = type.enumeration [
    "Partial"
    "Full"
  ];
  scalings = type.enumeration [
    "bilinear"
    "area"
    "bicubic"
    "lanczos"
  ];
  levels = structure "obs color levels" {
    standard_white = option_field type.integer;
    high_range_peak = option_field type.integer;
  };
  color = structure "obs color" {
    format = option_field color_formats;
    space = option_field color_spaces;
    range = option_field color_ranges;
    levels = field levels { default = { }; };
  };
  video = structure "obs video" {
    color = field color { default = { }; };
    scaling = option_field scalings;
  };
  file = structure "obs file" {
    name = option_field type.text;
  };
  size = structure "obs size" {
    megabytes = field type.integer { };
  };
  replay = structure "obs replay" {
    size = option_field size;
  };
  memberships = type.enumeration [
    "recording_exclusion"
    "recording_inclusion"
  ];
  track = structure "obs audio track" {
    name = option_field type.text;
    bitrate = option_field type.integer;
    recording = field memberships { default = "recording_exclusion"; };
  };
  channel_setups = type.enumeration [
    "Mono"
    "Stereo"
    "2.1"
    "4.0"
    "4.1"
    "5.1"
    "7.1"
  ];
  audio = structure "obs audio" {
    tracks = list_field track;
    rate = option_field type.integer;
    channels = option_field channel_setups;
  };
  reconnection = structure "obs reconnection" {
    delay = field duration { };
    attempts = field type.integer { };
  };
  address_families = type.enumeration [
    "IPv4+IPv6"
    "IPv4"
    "IPv6"
  ];
  streaming = structure "obs streaming" {
    reconnection = option_field reconnection;
    address_family = option_field address_families;
  };
  windows = type.enumeration [
    "window_presence"
    "tray_minimization"
  ];
  plugins = list_field type.derivation;
  codecs = list_field type.derivation;
  seconds =
    duration_value:
    if duration_value == null then
      0
    else
      (duration_value.milliseconds + 999) / 1000;
  present_entries = filterAttrs (_: value: value != null);
  feature = value: if value == null then null else value == "feature_presence";
  encoder_file =
    name: encoder:
    writeText name (
      toJSON (present_entries {
        inherit (encoder)
          rate_control
          bitrate
          preset
          multipass
          ;
        cqp = encoder.quantization;
        lookahead = feature encoder.lookahead;
        adaptive_quantization = feature encoder.adaptive_quantization;
        bf = encoder.bidirectional_frames;
      })
    );
  websocket_filter =
    settings:
    let
      fields = concatStringsSep ", " [
        "alerts_enabled: ${toJSON (settings.alerts == "alert_presence")}"
        "server_enabled: true"
        "server_port: ${toString settings.port}"
        "server_password: ($password | rtrimstr(\"\\n\"))"
      ];
    in
    writeText "obs-websocket.jq" "{${fields}}\n";
  websocket_path = ".config/obs-studio/plugin_config/obs-websocket/config.json";
  websocket_program =
    settings:
    writeShellApplication {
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
          --from-file "${websocket_filter settings}" > "$replacement"
        mv --force "$replacement" "$configuration"
      '';
    };
  theme_identity = "com.cymenixos.Theme";
  theme_path = ".config/obs-studio/themes/cymenixos.ovt";
  opaque_color = color_value: substring 0 7 color_value;
  palette_variables =
    palette:
    let
      inherit (palette) states;
    in
    {
      "--bg_window" = palette.background;
      "--bg_base" = palette.surface;
      "--text" = palette.foreground;
      "--text_light" = palette.foreground;
      "--text_muted" = palette.subtext;
      "--primary" = palette.accent;
      "--primary_light" = palette.highlight;
      "--border_color" = palette.border;
      "--input_bg" = palette.selection;
      "--danger" = states.error;
      "--warning" = states.warning;
      "--green3" = states.success;
    };
  color_line =
    variable: color_value: "    ${variable}: ${opaque_color color_value};";
  theme_variables =
    theme: font:
    let
      colors = optionalAttrs (theme != null) (palette_variables theme.palette);
      size_lines = optional (
        font != null
      ) "    --font_base_value: ${toString font.size};";
    in
    mapAttrsToList color_line colors ++ size_lines;
  theme_text =
    theme: font:
    let
      light_presence = theme != null && theme.mode == "light_mode";
      parent =
        if light_presence then "com.obsproject.Yami.Light" else "com.obsproject.Yami";
      dark = if light_presence then "false" else "true";
      name = if theme == null then "CymenixOS" else theme.name;
      variables = concatStringsSep "\n" (theme_variables theme font);
      font_rule = optionalString (font != null) ''

        QWidget {
            font-family: '${font.family}';
        }
      '';
    in
    ''
      @OBSThemeMeta {
          name: '${name}';
          id: '${theme_identity}';
          extends: '${parent}';
          author: 'CymenixOS';
          dark: '${dark}';
      }

      @OBSThemeVars {
      ${variables}
      }
    ''
    + font_rule;
  theme_program = writeShellApplication {
    name = "obs-theme-configuration";
    runtimeInputs = [
      coreutils
      gawk
    ];
    text = program_text "obs-theme-configuration";
  };
  start_arguments = {
    recording = "--startrecording";
    streaming = "--startstreaming";
    replay_buffer = "--startreplaybuffer";
    camera = "--startvirtualcam";
  };
  starts_directory = ./foreign_code/starts;
  desktop_entry_name = "com.obsproject.Studio.desktop";
  hotkey_modifiers = {
    SUPER = "command";
    WIN = "command";
    LOGO = "command";
    MOD4 = "command";
    CTRL = "control";
    CONTROL = "control";
    ALT = "alt";
    MOD1 = "alt";
    SHIFT = "shift";
  };
  hotkey_modifier_names = [
    "alt"
    "command"
    "control"
    "shift"
  ];
  hotkey =
    chord:
    let
      modifier_name = modifier: hotkey_modifiers.${toUpper modifier} or null;
      modifier_names = map modifier_name chord.modifiers;
      modifier = name: {
        inherit name;
        value = elem name modifier_names;
      };
    in
    toJSON [
      {
        key = "OBS_KEY_${toUpper chord.key}";
        modifiers = listToAttrs (map modifier hotkey_modifier_names);
      }
    ];
  hotkey_entry = chord: name: {
    inherit name;
    value = hotkey chord;
  };
  hotkey_entries =
    chord: names: if chord == null then [ ] else map (hotkey_entry chord) names;
  hotkeys =
    chords:
    listToAttrs (
      hotkey_entries chords.recording [
        "OBSBasic.StartRecording"
        "OBSBasic.StopRecording"
      ]
      ++ hotkey_entries chords.streaming [
        "OBSBasic.StartStreaming"
        "OBSBasic.StopStreaming"
      ]
      ++ hotkey_entries chords.replay.buffer [
        "OBSBasic.StartReplayBuffer"
        "OBSBasic.StopReplayBuffer"
      ]
      ++ hotkey_entries chords.replay.preservation [ "OBSBasic.ReplayBuffer.Save" ]
      ++ hotkey_entries chords.camera [
        "OBSBasic.StartVirtualCam"
        "OBSBasic.StopVirtualCam"
      ]
    );
  track_entries =
    position: track:
    let
      index = toString (position + 1);
    in
    [
      {
        name = "Track${index}Bitrate";
        value = track.bitrate;
      }
      {
        name = "Track${index}Name";
        value = track.name;
      }
    ];
  doubling = product: _: product * 2;
  track_weight =
    position: track:
    if track.recording == "recording_inclusion" then
      foldl' doubling 1 (range 1 position)
    else
      0;
  track_section =
    tracks:
    let
      entries = concatLists (imap0 track_entries tracks);
      weights = imap0 track_weight tracks;
    in
    optionalAttrs (tracks != [ ]) (
      listToAttrs entries // { RecTracks = foldl' add 0 weights; }
    );
  rate_section =
    rate:
    optionalAttrs (rate != null) {
      FPSType = 1;
      FPSNum = rate;
      FPSInt = rate;
      FPSDen = 1;
    };
  dimension_section =
    width_key: height_key: dimensions:
    optionalAttrs (dimensions != null) {
      ${width_key} = dimensions.width;
      ${height_key} = dimensions.height;
    };
  reconnection_section =
    value:
    optionalAttrs (value != null) {
      Reconnect = true;
      RetryDelay = seconds value.delay;
      MaxRetries = value.attempts;
    };
  replay_section =
    node_replay: adapter_replay:
    optionalAttrs (node_replay != null) {
      RecRB = true;
      RecRBTime = seconds node_replay.duration;
    }
    // optionalAttrs (adapter_replay.size != null) {
      RecRBSize = adapter_replay.size.megabytes;
    };
  profile_sections =
    {
      node,
      settings,
      directory,
    }:
    let
      inherit (settings.video) color;
      sections = {
        General.Name = settings.profile;
        Video =
          rate_section node.video.rate
          // dimension_section "BaseCX" "BaseCY" node.video.resolution.base
          // dimension_section "OutputCX" "OutputCY" node.video.resolution.output
          // present_entries {
            ColorFormat = color.format;
            ColorSpace = color.space;
            ColorRange = color.range;
            SdrWhiteLevel = color.levels.standard_white;
            HdrNominalPeakLevel = color.levels.high_range_peak;
            ScaleType = settings.video.scaling;
          };
        Output = {
          Mode = "Advanced";
        }
        // present_entries {
          FilenameFormatting = settings.file.name;
          IPFamily = settings.streaming.address_family;
        }
        // reconnection_section settings.streaming.reconnection;
        AdvOut = {
          RecFilePath = directory;
          RecEncoder = settings.encoders.file;
          RecAudioEncoder = settings.encoders.audio;
          Encoder = settings.encoders.stream;
          AudioEncoder = settings.encoders.audio;
        }
        // present_entries { RecFormat2 = node.file.container; }
        // present_entries (track_section settings.audio.tracks)
        // replay_section node.replay settings.replay;
        SimpleOutput = {
          FilePath = directory;
        }
        // present_entries { RecFormat2 = node.file.container; };
        Audio = present_entries {
          SampleRate = settings.audio.rate;
          ChannelSetup = settings.audio.channels;
        };
        Hotkeys = hotkeys node.chords;
      };
    in
    filterAttrs (_: section: section != { }) sections;
  binding = command: chord: { inherit chord command; };
  chord_bindings =
    chord: command: optional (chord != null) (binding command chord);
  output_start = output: readFile (starts_directory + "/${output}.sh");
  start_lines = outputs: concatStringsSep "" (map output_start outputs);
  start_argument = output: start_arguments.${output};
  output_presence = outputs: output: elem output outputs;
  sorted_outputs =
    outputs: filter (output_presence outputs) (attrNames start_arguments);
in
adapter {
  port = desktop.capture.recording;
  name = "obs";
  receivers = [
    desktop
    ports.preferences
  ];
  settings = structure "obs" {
    package = field type.derivation { default = packages.obs-studio; };
    inherit plugins codecs;
    profile = field type.text { default = "Untitled"; };
    window = field windows { default = "window_presence"; };
    patience = option_field duration;
    encoders = field encoders { default = { }; };
    video = field video { default = { }; };
    file = field file { default = { }; };
    replay = field replay { default = { }; };
    audio = field audio { default = { }; };
    streaming = field streaming { default = { }; };
    websocket = field websocket { };
  };
  implementation =
    {
      node,
      settings,
      dependencies,
      entries,
      ...
    }:
    let
      theme_concern = cymenixos.concern {
        port = ports.flavors.appearance.theme;
        interface = dependencies.theme;
        exception = node.appearance.theme;
        path = [
          "appearance"
          "theme"
        ];
      };
      text_font_concern = cymenixos.concern {
        port = ports.flavors.appearance.fonts.text;
        interface = dependencies.fonts.text;
        exception = node.appearance.fonts.text;
        path = [
          "appearance"
          "fonts"
          "text"
        ];
      };
      theme = theme_concern.value;
      font = text_font_concern.value;
      theme_presence = theme != null || font != null;
      theme_file = writeText "cymenixos.ovt" (theme_text theme font);
      theme_files = optional theme_presence {
        path = theme_path;
        source = "${theme_file}";
      };
      theme_selection = if theme_presence then "presence" else "absence";
      theme_step =
        program_step "obs_theme_configuration" (getExe theme_program)
          [
            theme_identity
            theme_selection
          ]
          [ ];
      home = account_home entries.user;
      directory = "${home}/${dependencies.directories.paths.videos}";
      profile_directory = ".config/obs-studio/basic/profiles/${settings.profile}";
      outputs = sorted_outputs node.start.outputs;
      launch_arguments = [
        "--profile"
        settings.profile
        "--multi"
        "--disable-missing-files-check"
        "--disable-updater"
      ]
      ++ optional (settings.window == "tray_minimization") "--minimize-to-tray"
      ++ map start_argument outputs;
      placeholders = {
        "@launch_arguments@" = escapeShellArgs launch_arguments;
        "@profile@" = settings.profile;
        "@patience@" = toString (seconds settings.patience);
        "@output_starts@" = start_lines outputs;
      };
      placeholder_names = attrNames placeholders;
      placeholder_value = name: placeholders.${name};
      placeholder_values = map placeholder_value placeholder_names;
      rendered_text =
        name: replaceStrings placeholder_names placeholder_values (program_text name);
      launcher = writeShellApplication {
        name = "obs-launch";
        text = rendered_text "obs-launch";
      };
      script_text =
        name:
        replaceStrings
          [ "@stop_obs@" "@obs_launch@" ]
          [
            (rendered_text "stop-obs")
            (getExe launcher)
          ]
          (rendered_text name);
      control_program =
        name: tool:
        writeShellApplication {
          inherit name;
          runtimeInputs = [
            coreutils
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
        runtimeInputs = [ coreutils ];
        text = rendered_text "obs-reset-config";
      };
      desktop_entry = writeText desktop_entry_name (
        replaceStrings [ "@obs_toggle@" ] [ (getExe studio_toggle) ] (
          readFile ./foreign_code/com.obsproject.Studio.desktop
        )
      );
      studio = packages.wrapOBS.override { obs-studio = settings.package; } {
        inherit (settings) plugins;
      };
      profile_text = toINI { } (profile_sections {
        inherit node settings directory;
      });
      basic_file = writeText "basic.ini" profile_text;
      file_encoder_file = encoder_file "recordEncoder.json" settings.encoders.parameters.file;
      stream_encoder_file = encoder_file "streamEncoder.json" settings.encoders.parameters.stream;
      profile_file = name: source: {
        path = "${profile_directory}/${name}";
        inherit source;
      };
      files = [
        (profile_file "basic.ini" "${basic_file}")
        (profile_file "recordEncoder.json" "${file_encoder_file}")
        (profile_file "streamEncoder.json" "${stream_encoder_file}")
        {
          path = ".local/share/applications/${desktop_entry_name}";
          source = "${desktop_entry}";
        }
      ]
      ++ theme_files;
      directories = [ { path = ".config/obs-studio/basic/scenes"; } ];
      directory_step =
        program_step "recording_directory" "${coreutils}/bin/mkdir"
          [
            "--parents"
            directory
          ]
          [ ];
      websocket_step = program_step "obs_websocket_configuration" (getExe (
        websocket_program settings.websocket
      )) [ settings.websocket.password_file ] [ ];
      activation.steps = [
        directory_step
        websocket_step
        theme_step
      ];
      key_bindings =
        chord_bindings node.chords.application (getExe studio_toggle)
        ++ chord_bindings node.chords.recording "obs-record-toggle"
        ++ chord_bindings node.chords.streaming "obs-stream-toggle"
        ++ chord_bindings node.chords.replay.buffer "obs-replay-toggle"
        ++ chord_bindings node.chords.replay.preservation "obs-replay-save"
        ++ chord_bindings node.chords.camera "obs-vcam-toggle";
      programs = [
        studio
        launcher
      ]
      ++ settings.codecs
      ++ [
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
    {
      errors = theme_concern.errors ++ text_font_concern.errors;
      interface = {
        command = getExe studio_toggle;
        desktop_entry = desktop_entry_name;
        media_types = [ ];
      };
      contributions = [
        (contribution desktop { inherit key_bindings; })
        (contribution ports.preferences {
          inherit
            programs
            files
            directories
            activation
            persistence
            ;
        })
      ];
    };
}
