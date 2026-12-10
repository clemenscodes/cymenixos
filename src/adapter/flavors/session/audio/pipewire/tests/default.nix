{ cymenixos, platform, ... }:
let
  inherit (builtins)
    attrNames
    baseNameOf
    elemAt
    ;
  inherit (cymenixos)
    contribution
    filling
    packages
    type
    ;
  inherit (packages) lib pipewire writeText;
  inherit (lib) concatMapStrings;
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
  quantum_preference.session.audio.clock.quantum = 256;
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
    }:
    writeText "10-clock.conf" ''
      context.properties = {
        default.clock.rate = ${rate}
        default.clock.allowed-rates = [ ${allowed_rates} ]
        default.clock.quantum = ${quantum}
        default.clock.min-quantum = 32
        default.clock.max-quantum = 2048
      }
    '';
  flavor_clock = {
    rate = "48000";
    allowed_rates = "48000";
    quantum = "1024";
  };
  quantum_clock = flavor_clock // {
    quantum = "256";
  };
  rate_clock = flavor_clock // {
    allowed_rates = "44100 48000";
  };
  plugin_library =
    package: plugin:
    "${package}/lib/alsa-lib/libasound_module_${plugin}_pipewire.so";
  native_line = plugin: "  libs.native = ${plugin_library pipewire plugin} ;\n";
  compatibility_line =
    plugin: "  libs.32Bit = ${plugin_library compatibility_package plugin} ;\n";
  library_text = plugin: line: line plugin;
  plugin_block =
    library_lines: plugin:
    "${plugin}_type.pipewire {\n"
    + concatMapStrings (library_text plugin) library_lines
    + "}\n";
  definition_line = name: "<${pipewire}/share/alsa/alsa.conf.d/${name}>\n";
  alsa_file =
    library_lines:
    writeText "asoundrc" (
      concatMapStrings (plugin_block library_lines) [
        "pcm"
        "ctl"
      ]
      + concatMapStrings definition_line [
        "50-pipewire.conf"
        "99-pipewire-default.conf"
      ]
    );
  plain_alsa_file = alsa_file [ native_line ];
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
    name = "the home receives the programs of the sound server";
    outcome = fixture.program_names default_audio.contributions;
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
    name = "the clock states the rate, the allowed rates and the quantum of the port";
    outcome = clock_source default_audio;
    expectation = "${clock_file flavor_clock}";
  }
  {
    name = "the quantum alice prefers reaches her clock, and bob keeps that of the flavor";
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
]
