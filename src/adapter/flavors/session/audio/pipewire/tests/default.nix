{
  cymenixos,
  fixture,
  ...
}:
let
  inherit (builtins)
    attrNames
    baseNameOf
    elemAt
    filter
    head
    mapAttrs
    match
    readFile
    ;
  inherit (cymenixos)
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
  home_values =
    stated_instance:
    map (
      value:
      cymenixos.filling {
        type = cymenixos.linux.structures.channels.home;
        inherit value;
      }
    ) stated_instance.realization.home;
  adapter = cymenixos.tree.nodes."flavors/session/audio".adapters.pipewire;
  clock_path = ".config/pipewire/pipewire.conf.d/10-clock.conf";
  alsa_path = ".config/alsa/asoundrc";
  switch_text = readFile ../output_switch.sh;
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
  period_preference.session.audio.clock.period = {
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
  period_audio = audio_instance { alice = period_preference; };
  period_audio_bob = audio_instance {
    alice = period_preference;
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
      increment = 2;
      limit = 150;
    };
  };
  server_package = packages.emptyDirectory;
  server_audio = audio_instance {
    flavor = audio_flavor // {
      session.audio = {
        adapter = "pipewire";
        adapters.pipewire.package = server_package;
      };
    };
  };
  server_programs = map (service: service.invocation.program) (
    cymenixos.linux.field_values [
      "session"
      "services"
      "login"
    ] (home_values server_audio)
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
  clock_source = audio: fixture.file_source clock_path (home_values audio);
  alsa_source = audio: fixture.file_source alsa_path (home_values audio);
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
  period_clock = flavor_clock // {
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
  dependency_key =
    name:
    let
      dependency = adapter.dependencies.${name};
    in
    (dependency.element or dependency).port.key;
  login_services = cymenixos.linux.field_values [
    "session"
    "services"
    "login"
  ] (home_values default_audio);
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
  wrapper_hooks =
    package:
    filter (name: match ".*(make-.*wrapper-hook|wrap-.*hook).*" name != null) (
      map (input: input.name or "") (package.nativeBuildInputs or [ ])
    );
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
    name = "pipewire needs the audio of the machine and reads its realtime priority";
    outcome = map dependency_key (attrNames adapter.dependencies);
    expectation = [
      "flavors.(flavor).audio.server"
      "flavors.(flavor).security.realtime_priority"
    ];
  }
  {
    name = "pipewire offers the home and the audio of the interface linux";
    outcome = adapter.realizations;
    expectation = [
      "home"
      "audio"
    ];
  }
  {
    name = "a machine with pipewire as the sound server of its users assembles";
    outcome = map cymenixos.error.description default_audio.errors;
    expectation = [ ];
  }
  {
    name = "the home receives the programs of the sound server and no mixer by default";
    outcome = fixture.program_names (home_values default_audio);
    expectation = [
      "pipewire"
      "wireplumber"
      "pulseaudio"
    ];
  }
  {
    name = "the mixer alice names reaches her home";
    outcome = fixture.program_names (home_values mixer_audio);
    expectation = [
      "pipewire"
      "wireplumber"
      "pulseaudio"
      "pavucontrol"
    ];
  }
  {
    name = "the home receives the clock and the configuration of alsa";
    outcome = fixture.entry_paths "files" (home_values default_audio);
    expectation = [
      clock_path
      alsa_path
    ];
  }
  {
    name = "the home retains the volumes and default devices of wireplumber across starts";
    outcome = cymenixos.linux.field_values [
      "persistence"
      "directories"
    ] (home_values default_audio);
    expectation = [ ".local/state/wireplumber" ];
  }
  {
    name = "pipewire offers the switch of the outputs only where the port states outputs";
    outcome = {
      plain = builtins.elem "audio-output-switch" (
        fixture.program_names (home_values default_audio)
      );
      switching = builtins.elem "audio-output-switch" (
        fixture.program_names (home_values output_audio)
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
    outcome = fixture.session_variables (home_values default_audio);
    expectation = [ ];
  }
  {
    name =
      "the clock states the rate, the allowed rates and the period of the port with its bounds,"
      + " the quantum of pipewire";
    outcome = clock_source default_audio;
    expectation = "${clock_file flavor_clock}";
  }
  {
    name =
      "the period and the bounds alice prefers reach her clock as its quantum, "
      + "and bob retains those of the flavor";
    outcome = {
      alice = clock_source period_audio;
      bob = clock_source period_audio_bob;
    };
    expectation = {
      alice = "${clock_file period_clock}";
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
    outcome = (head default_audio.realization.audio).socket;
    expectation = {
      protocol = "pulseaudio";
      path = "pulse/native";
    };
  }
  {
    name = "pipewire serves its clients the protocols pipewire and pulseaudio";
    outcome = (head default_audio.realization.audio).protocols;
    expectation = [
      "pipewire"
      "pulseaudio"
    ];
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
    name = "the switch of the outputs responds with the title and sends no notification";
    outcome = {
      response = match ".*printf [^\n]*titles.*" switch_text != null;
      notification = match ".*notify-send.*" switch_text != null;
    };
    expectation = {
      response = true;
      notification = false;
    };
  }
  {
    name = "pipewire raises, lowers and mutes the default output by five percent through wpctl";
    outcome = action_summaries default_audio.interface.volume.sink;
    expectation = {
      raising = volume_invocation [
        "set-volume"
        "@DEFAULT_AUDIO_SINK@"
        "5%+"
      ];
      lowering = volume_invocation [
        "set-volume"
        "@DEFAULT_AUDIO_SINK@"
        "5%-"
      ];
      muting = volume_invocation [
        "set-mute"
        "@DEFAULT_AUDIO_SINK@"
        "toggle"
      ];
    };
  }
  {
    name = "the increment and the limit alice states reach the actions of her default input";
    outcome = action_summaries limit_audio.interface.volume.source;
    expectation = {
      raising = volume_invocation [
        "set-volume"
        "--limit"
        "1.50"
        "@DEFAULT_AUDIO_SOURCE@"
        "2%+"
      ];
      lowering = volume_invocation [
        "set-volume"
        "@DEFAULT_AUDIO_SOURCE@"
        "2%-"
      ];
      muting = volume_invocation [
        "set-mute"
        "@DEFAULT_AUDIO_SOURCE@"
        "toggle"
      ];
    };
  }
  {
    name = "the package of its settings runs the services of the sound server";
    outcome = server_programs;
    expectation = [
      "${server_package}/bin/pipewire"
      "${wireplumber}/bin/wireplumber"
      "${server_package}/bin/pipewire-pulse"
    ];
  }
  {
    name = "the package of its settings names the plugins and devices of alsa";
    outcome = alsa_source server_audio;
    expectation = "${server_alsa_file}";
  }
  {
    name = "pipewire offers the check of a machine the probes of its sound server and its realtime";
    outcome = map (stated_probe: stated_probe.expectation) (
      cymenixos.linux.field_values [ "probes" ] (home_values default_audio)
    );
    expectation = [
      "pipewire running for alice"
      "wireplumber running for alice"
      "pipewire of alice in realtime"
    ];
  }
  {
    name = "pipewire and wireplumber run under their own names, which nixpkgs wraps in no program";
    outcome = map wrapper_hooks [
      cymenixos.packages.pipewire
      cymenixos.packages.wireplumber
    ];
    expectation = [
      [ ]
      [ ]
    ];
  }
]
