{ cymenixos, platform, ... }:
let
  inherit (builtins)
    attrNames
    baseNameOf
    elemAt
    mapAttrs
    ;
  inherit (cymenixos)
    contribution
    filling
    packages
    type
    ;
  inherit (packages)
    lib
    pavucontrol
    pipewire
    wireplumber
    writeText
    ;
  inherit (lib) concatMapStrings getExe;
  fixture = import ../../../../tests/fixture { inherit cymenixos platform; };
  adapter = cymenixos.tree.nodes."flavors/session/audio".adapters.pipewire;
  clock_path = ".config/pipewire/pipewire.conf.d/10-clock.conf";
  alsa_path = ".config/alsa/asoundrc";
  audio_flavor = {
    audio.server.adapter = "pipewire";
    services.message_bus.adapter = "dbus";
    security = {
      realtime_priority.adapter = "rtkit";
      authorization.adapter = "polkit";
    };
    session.audio.adapter = "pipewire";
  };
  audio_instance =
    arguments:
    fixture.instance (
      {
        scope = "session";
        key = "audio";
        flavor = audio_flavor;
      }
      // arguments
    );
  quantum_preference.session.audio.clock.quantum = {
    size = 256;
    minimum = 64;
    maximum = 4096;
  };
  mixer_preference.session.audio.mixer = packages.pavucontrol;
  rate_preference.session.audio.clock.allowed_rates = [
    44100
    48000
  ];
  compatibility_package = packages.emptyDirectory;
  compatibility_preference.session.audio.adapters.pipewire.compatibility.package =
    compatibility_package;
  default_audio = audio_instance { };
  quantum_audio = audio_instance { alice = quantum_preference; };
  quantum_audio_bob = audio_instance {
    alice = quantum_preference;
    user = "bob";
  };
  rate_audio = audio_instance { alice = rate_preference; };
  mixer_audio = audio_instance { alice = mixer_preference; };
  compatibility_audio = audio_instance { alice = compatibility_preference; };
  output_preference.session.audio.outputs = [
    {
      device = "Scarlett 2i2";
      title = "Scarlett";
    }
    {
      device = "Arctis";
      title = "Headset";
    }
  ];
  output_audio = audio_instance { alice = output_preference; };
  limit_audio = audio_instance {
    alice.session.audio.volume = {
      step = 2;
      limit = 150;
    };
  };
  server_package = packages.emptyDirectory;
  server_audio = audio_instance {
    flavor = audio_flavor // {
      audio.server = {
        adapter = "pipewire";
        adapters.pipewire.package = server_package;
      };
    };
  };
  server_programs = map (service: service.invocation.program) (
    contribution.values [
      "session"
      "services"
      "login"
    ] server_audio.contributions
  );
  volume_program = "${wireplumber}/bin/wpctl";
  argument_text = argument: argument.text;
  invocation_summary = invocation: {
    inherit (invocation) program;
    arguments = map argument_text invocation.arguments;
  };
  action_summaries = actions: mapAttrs (_: invocation_summary) actions;
  volume_invocation = arguments: {
    program = volume_program;
    inherit arguments;
  };
  bare_audio = fixture.instance {
    scope = "session";
    key = "audio";
    flavor.session.audio.adapter = "pipewire";
  };
  clock_source = audio: fixture.file_source clock_path audio.contributions;
  alsa_source = audio: fixture.file_source alsa_path audio.contributions;
  clock_file =
    {
      rate,
      allowed_rates,
      quantum,
      minimum_quantum,
      maximum_quantum,
    }:
    writeText "10-clock.conf" ''
      context.properties = {
        default.clock.rate = ${rate}
        default.clock.allowed-rates = [ ${allowed_rates} ]
        default.clock.quantum = ${quantum}
        default.clock.min-quantum = ${minimum_quantum}
        default.clock.max-quantum = ${maximum_quantum}
      }
    '';
  flavor_clock = {
    rate = "48000";
    allowed_rates = "48000";
    quantum = "1024";
    minimum_quantum = "32";
    maximum_quantum = "2048";
  };
  quantum_clock = flavor_clock // {
    quantum = "256";
    minimum_quantum = "64";
    maximum_quantum = "4096";
  };
  rate_clock = flavor_clock // {
    allowed_rates = "44100 48000";
  };
  plugin_library =
    package: plugin:
    "${package}/lib/alsa-lib/libasound_module_${plugin}_pipewire.so";
  package_native_line =
    package: plugin: "  libs.native = ${plugin_library package plugin} ;\n";
  native_line = package_native_line pipewire;
  compatibility_line =
    plugin: "  libs.32Bit = ${plugin_library compatibility_package plugin} ;\n";
  library_text = plugin: line: line plugin;
  plugin_block =
    library_lines: plugin:
    "${plugin}_type.pipewire {\n"
    + concatMapStrings (library_text plugin) library_lines
    + "}\n";
  definition_line =
    package: name: "<${package}/share/alsa/alsa.conf.d/${name}>\n";
  package_alsa_file =
    package: library_lines:
    writeText "asoundrc" (
      concatMapStrings (plugin_block library_lines) [
        "pcm"
        "ctl"
      ]
      + concatMapStrings (definition_line package) [
        "50-pipewire.conf"
        "99-pipewire-default.conf"
      ]
    );
  alsa_file = package_alsa_file pipewire;
  plain_alsa_file = alsa_file [ native_line ];
  server_alsa_file = package_alsa_file server_package [
    (package_native_line server_package)
  ];
  compatibility_alsa_file = alsa_file [
    native_line
    compatibility_line
  ];
  filled_settings = filling {
    type = adapter.settings;
    value = { };
  };
  settings_errors =
    value:
    map (stated_error: stated_error.variant) (
      type.errors {
        type = adapter.settings;
        inherit value;
      }
    );
  dependency_key = name: adapter.dependencies.${name}.port.key;
  receiver_key = receiver: receiver.key;
  login_services = contribution.values [
    "session"
    "services"
    "login"
  ] default_audio.contributions;
  service_name = service: service.name;
  pulse_program = (elemAt login_services 2).invocation.program;
  error_summary = stated_error: {
    inherit (stated_error) variant path;
  };
  audio_path = user: [
    "preferences"
    user
    "flavors"
    "console"
    "session"
    "audio"
  ];
in
[
  {
    name = "pipewire offers no package of compatibility by default";
    outcome = filled_settings.compatibility.package;
    expectation = null;
  }
  {
    name = "a package of compatibility that is text is no setting of pipewire";
    outcome = settings_errors { compatibility.package = "pipewire"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "pipewire needs the audio of the machine";
    outcome = map dependency_key (attrNames adapter.dependencies);
    expectation = [ "flavors.(flavor).audio.server" ];
  }
  {
    name = "pipewire contributes the home of its user alone";
    outcome = map receiver_key adapter.receivers;
    expectation = [ "preferences.(user)" ];
  }
  {
    name = "a machine with pipewire as the sound server of its users assembles";
    outcome = map cymenixos.error.description default_audio.errors;
    expectation = [ ];
  }
  {
    name = "the home receives the programs of the sound server and no mixer by default";
    outcome = fixture.program_names default_audio.contributions;
    expectation = [
      "pipewire"
      "wireplumber"
      "pulseaudio"
    ];
  }
  {
    name = "the mixer alice names reaches her home";
    outcome = fixture.program_names mixer_audio.contributions;
    expectation = [
      "pipewire"
      "wireplumber"
      "pulseaudio"
      "pavucontrol"
    ];
  }
  {
    name = "the home receives the clock and the configuration of alsa";
    outcome = fixture.entry_paths "files" default_audio.contributions;
    expectation = [
      clock_path
      alsa_path
    ];
  }
  {
    name = "the home keeps the volumes and default devices of wireplumber across starts";
    outcome = cymenixos.contribution.values [
      "persistence"
      "directories"
    ] default_audio.contributions;
    expectation = [ ".local/state/wireplumber" ];
  }
  {
    name = "pipewire offers the switch of the outputs only where the port states outputs";
    outcome = {
      plain = builtins.elem "audio-output-switch" (
        fixture.program_names default_audio.contributions
      );
      switching = builtins.elem "audio-output-switch" (
        fixture.program_names output_audio.contributions
      );
    };
    expectation = {
      plain = false;
      switching = true;
    };
  }
  {
    name = "pipewire starts three services for its user at the login";
    outcome = map service_name login_services;
    expectation = [
      "pipewire"
      "wireplumber"
      "pipewire_pulse"
    ];
  }
  {
    name = "the service pipewire_pulse runs the program pipewire-pulse";
    outcome = baseNameOf pulse_program;
    expectation = "pipewire-pulse";
  }
  {
    name = "pipewire sets no variable of the session, so no library path leaks";
    outcome = fixture.session_variables default_audio.contributions;
    expectation = [ ];
  }
  {
    name =
      "the clock states the rate, the allowed rates and the quantum "
      + "of the port with its bounds";
    outcome = clock_source default_audio;
    expectation = "${clock_file flavor_clock}";
  }
  {
    name =
      "the quantum and the bounds alice prefers reach her clock, "
      + "and bob keeps those of the flavor";
    outcome = {
      alice = clock_source quantum_audio;
      bob = clock_source quantum_audio_bob;
    };
    expectation = {
      alice = "${clock_file quantum_clock}";
      bob = "${clock_file flavor_clock}";
    };
  }
  {
    name = "the rates alice prefers reach her clock";
    outcome = clock_source rate_audio;
    expectation = "${clock_file rate_clock}";
  }
  {
    name = "the configuration of alsa names no library of 32 bits by default";
    outcome = alsa_source default_audio;
    expectation = "${plain_alsa_file}";
  }
  {
    name = "a package of compatibility names its plugins for programs of 32 bits";
    outcome = alsa_source compatibility_audio;
    expectation = "${compatibility_alsa_file}";
  }
  {
    name =
      "a flavor without the audio of the machine "
      + "refuses the sound server of every user";
    outcome = map error_summary bare_audio.errors;
    expectation = [
      {
        variant = "dependency_absence";
        path = audio_path "alice";
      }
      {
        variant = "dependency_absence";
        path = audio_path "bob";
      }
    ];
  }
  {
    name = "pipewire offers the socket of Pulse below the runtime directory of its user";
    outcome = default_audio.interface.socket;
    expectation = {
      protocol = "pulseaudio";
      path = "pulse/native";
    };
  }
  {
    name = "pipewire offers no mixer and no switch of the outputs without them";
    outcome = {
      inherit (default_audio.interface) mixer output_switch;
    };
    expectation = {
      mixer = null;
      output_switch = null;
    };
  }
  {
    name = "pipewire offers the command of the mixer alice names";
    outcome = mixer_audio.interface.mixer.command;
    expectation = getExe pavucontrol;
  }
  {
    name = "pipewire offers the switch of the outputs where the port states outputs";
    outcome = baseNameOf output_audio.interface.output_switch.program;
    expectation = "audio-output-switch";
  }
  {
    name = "pipewire raises, lowers and mutes the default output by five percent through wpctl";
    outcome = action_summaries default_audio.interface.volume.sink;
    expectation = {
      raise = volume_invocation [
        "set-volume"
        "@DEFAULT_AUDIO_SINK@"
        "5%+"
      ];
      lower = volume_invocation [
        "set-volume"
        "@DEFAULT_AUDIO_SINK@"
        "5%-"
      ];
      mute = volume_invocation [
        "set-mute"
        "@DEFAULT_AUDIO_SINK@"
        "toggle"
      ];
    };
  }
  {
    name = "the step and the limit alice states reach the actions of her default input";
    outcome = action_summaries limit_audio.interface.volume.source;
    expectation = {
      raise = volume_invocation [
        "set-volume"
        "--limit"
        "1.50"
        "@DEFAULT_AUDIO_SOURCE@"
        "2%+"
      ];
      lower = volume_invocation [
        "set-volume"
        "@DEFAULT_AUDIO_SOURCE@"
        "2%-"
      ];
      mute = volume_invocation [
        "set-mute"
        "@DEFAULT_AUDIO_SOURCE@"
        "toggle"
      ];
    };
  }
  {
    name = "the package of the audio of the machine runs the services of the sound server";
    outcome = server_programs;
    expectation = [
      "${server_package}/bin/pipewire"
      "${wireplumber}/bin/wireplumber"
      "${server_package}/bin/pipewire-pulse"
    ];
  }
  {
    name = "the package of the audio of the machine names the plugins and devices of alsa";
    outcome = alsa_source server_audio;
    expectation = "${server_alsa_file}";
  }
]
