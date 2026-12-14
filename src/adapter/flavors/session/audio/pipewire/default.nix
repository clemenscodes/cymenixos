{ cymenixos, ... }:
let
  inherit (builtins)
    concatStringsSep
    readFile
    replaceStrings
    stringLength
    ;
  inherit (packages)
    gnugrep
    gnused
    lib
    procps
    pulseaudio
    wireplumber
    writeShellApplication
    writeText
    ;
  inherit (lib)
    concatMapStrings
    escapeShellArg
    escapeShellArgs
    getExe
    optional
    optionals
    ;
  output_device = output: output.device;
  output_title = output: output.title;
  switch_placeholders = [
    "@devices@"
    "@titles@"
  ];
  output_switch =
    outputs:
    let
      switch_values = [
        (escapeShellArgs (map output_device outputs))
        (escapeShellArgs (map output_title outputs))
      ];
    in
    writeShellApplication {
      name = "audio-output-switch";
      runtimeInputs = [
        gnused
        wireplumber
      ];
      text = replaceStrings switch_placeholders switch_values (
        readFile ./output_switch.sh
      );
    };
  percent_text =
    percent:
    let
      integral_part = percent / 100;
      fractional_part = percent - integral_part * 100;
      fraction_text = toString fractional_part;
      padding = if stringLength fraction_text == 1 then "0" else "";
    in
    "${toString integral_part}.${padding}${fraction_text}";
  inherit (cymenixos)
    adapter
    packages
    ports
    process
    structure
    type
    ;
  inherit (structure) field;
  inherit (cymenixos.services) service;
  login_services = pipewire: [
    (service "pipewire" "${pipewire}/bin/pipewire")
    (service "wireplumber" "${wireplumber}/bin/wireplumber")
    (service "pipewire_pulse" "${pipewire}/bin/pipewire-pulse")
  ];
  foreign_text = name: readFile (./foreign_code + "/${name}");
  alsa_inclusion =
    pipewire: name:
    let
      alsa_directory = "${pipewire}/share/alsa/alsa.conf.d";
    in
    replaceStrings [ "@definition@" ] [ "${alsa_directory}/${name}" ] (
      foreign_text "inclusion.conf"
    );
  volume_program = "${wireplumber}/bin/wpctl";
  volume_targets = {
    sink = "@DEFAULT_AUDIO_SINK@";
    source = "@DEFAULT_AUDIO_SOURCE@";
  };
  volume_actions =
    volume: target_name:
    let
      target = volume_targets.${target_name};
      increment = toString volume.increment;
      limit_arguments = optionals (volume.limit != null) [
        "--limit"
        (percent_text volume.limit)
      ];
      raise_arguments = [
        "set-volume"
      ]
      ++ limit_arguments
      ++ [
        target
        "${increment}%+"
      ];
      lower_arguments = [
        "set-volume"
        target
        "${increment}%-"
      ];
      mute_arguments = [
        "set-mute"
        target
        "toggle"
      ];
    in
    {
      raising = process.invocation volume_program raise_arguments;
      lowering = process.invocation volume_program lower_arguments;
      muting = process.invocation volume_program mute_arguments;
    };
  alsa_definitions = [
    "50-pipewire.conf"
    "99-pipewire-default.conf"
  ];
  compatibility = structure "session pipewire compatibility" {
    package = field (type.option type.derivation) { default = null; };
  };
  clock_placeholders = [
    "@rate@"
    "@allowed_rates@"
    "@quantum@"
    "@minimum_quantum@"
    "@maximum_quantum@"
  ];
  plugin_placeholders = [
    "@plugin@"
    "@native_library@"
    "@compatibility_library@"
  ];
  probe = name: program: expectation: {
    inherit name expectation;
    invocation = process.invocation (getExe program) [ ];
  };
  sound_probes =
    account: realtime_presence:
    let
      account_text = escapeShellArg account;
      sound_program = writeShellApplication {
        name = "pipewire-sound-probe";
        runtimeInputs = [ procps ];
        text = ''
          pgrep --quiet --uid ${account_text} --exact pipewire
        '';
      };
      session_manager_program = writeShellApplication {
        name = "pipewire-session-manager-probe";
        runtimeInputs = [ procps ];
        text = ''
          pgrep --quiet --uid ${account_text} --exact wireplumber
        '';
      };
      realtime_program = writeShellApplication {
        name = "pipewire-realtime-probe";
        runtimeInputs = [
          gnugrep
          procps
        ];
        text = ''
          sound_process=$(pgrep --uid ${account_text} --exact --oldest pipewire)
          scheduling_classes=$(ps -L --pid "$sound_process" --format cls=)
          if ! grep --quiet --extended-regexp 'FF|RR' <<< "$scheduling_classes"
          then
            echo "probe: no realtime thread in pipewire of ${account}"
            exit 1
          fi
        '';
      };
    in
    [
      (probe "sound" sound_program "pipewire running for ${account}")
      (probe "session_manager" session_manager_program
        "wireplumber running for ${account}"
      )
    ]
    ++ optional realtime_presence (
      probe "realtime" realtime_program "pipewire of ${account} in realtime"
    );
in
adapter {
  port = ports.flavors.session.audio;
  name = "pipewire";
  dependencies = {
    machine_audio = type.adapter ports.flavors.audio.server;
    realtime_priority = type.option (
      type.adapter ports.flavors.security.realtime_priority
    );
  };
  kernel_interfaces = [ "linux" ];
  realizations = [
    "home"
    "audio"
  ];
  settings = structure "session pipewire" {
    package = field type.derivation { default = packages.pipewire; };
    compatibility = field compatibility { default = { }; };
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
      pipewire = settings.package;
      probes = sound_probes entries.user (dependencies.realtime_priority != null);
      inherit (node)
        clock
        mixer
        outputs
        volume
        ;
      inherit (clock) period;
      compatibility_package = settings.compatibility.package;
      allowed_rates = concatStringsSep " " (map toString clock.allowed_rates);
      clock_values = [
        (toString clock.rate)
        allowed_rates
        (toString period.size)
        (toString period.minimum)
        (toString period.maximum)
      ];
      clock_configuration = writeText "10-clock.conf" (
        replaceStrings clock_placeholders clock_values (foreign_text "10-clock.conf")
      );
      compatibility_presence = compatibility_package != null;
      plugin_template =
        if compatibility_presence then
          foreign_text "compatibility_plugin.conf"
        else
          foreign_text "plugin.conf";
      compatibility_library =
        plugin_file:
        if compatibility_presence then
          "${compatibility_package}/${plugin_file}"
        else
          "";
      plugin_libraries =
        plugin_name:
        let
          plugin_file = "lib/alsa-lib/libasound_module_${plugin_name}_pipewire.so";
          plugin_values = [
            plugin_name
            "${pipewire}/${plugin_file}"
            (compatibility_library plugin_file)
          ];
        in
        replaceStrings plugin_placeholders plugin_values plugin_template;
      alsa_plugins = plugin_libraries "pcm" + plugin_libraries "ctl";
      alsa_devices = concatMapStrings (alsa_inclusion pipewire) alsa_definitions;
      alsa_configuration = writeText "asoundrc" (alsa_plugins + alsa_devices);
      switch_presence = outputs != [ ];
      switch = output_switch outputs;
      switch_invocation = process.invocation "${switch}/bin/audio-output-switch" [ ];
      mixer_application = {
        command = getExe mixer;
        media_types = [ ];
      };
    in
    {
      interface = {
        mixer = if mixer == null then null else mixer_application;
        output_switch = if switch_presence then switch_invocation else null;
        volume = {
          sink = volume_actions volume "sink";
          source = volume_actions volume "source";
        };
        realization.audio = [
          {
            socket = {
              protocol = "pulseaudio";
              path = "pulse/native";
            };
            protocols = [
              "pipewire"
              "pulseaudio"
            ];
          }
        ];
        realization.home = [
          {
            programs = [
              pipewire
              wireplumber
              pulseaudio
            ]
            ++ optional (mixer != null) mixer
            ++ optional switch_presence switch;
            files = [
              {
                path = ".config/pipewire/pipewire.conf.d/10-clock.conf";
                source = "${clock_configuration}";
              }
              {
                path = ".config/alsa/asoundrc";
                source = "${alsa_configuration}";
              }
            ];
            session.services.login = login_services pipewire;
            persistence.directories = [ ".local/state/wireplumber" ];
            inherit probes;
          }
        ];
      };
    };
}
