{
  cymenixos,
  fixture,
}:
let
  inherit (cymenixos) filling type;
  inherit (builtins)
    attrNames
    filter
    head
    match
    ;
  inherit (fixture) instance program_names entry_paths;
  mpd =
    cymenixos.tree.nodes."flavors/applications/media/music/server".adapters.mpd;
  key = "media.music.server.adapters.mpd";
  script_text = arguments: arguments.text;
  text_packages = cymenixos.packages // {
    writeShellApplication = script_text;
    writeText = _: text: text;
  };
  text_mpd = import ../. {
    cymenixos = cymenixos // {
      packages = text_packages;
    };
  };
  text_settings = filling {
    type = mpd.settings;
    value = { };
  };
  server_dependencies = {
    directories.paths.music = "Music";
    audio.protocols = [
      "pulseaudio"
      "alsa"
    ];
    discovery = { };
  };
  dependency_services =
    dependencies: settings_value:
    let
      outcome = text_mpd.implementation {
        node.default_server = null;
        settings = filling {
          type = mpd.settings;
          value = settings_value;
        };
        entries.adapter = "mpd";
        inherit dependencies;
      };
    in
    cymenixos.linux.field_values [
      "session"
      "services"
      "login"
    ] outcome.interface.realization.home;
  dependency_configuration =
    dependencies: settings_value:
    let
      service = head (dependency_services dependencies settings_value);
    in
    head (match configuration_pattern service.invocation.program);
  text_configuration = dependency_configuration server_dependencies;
  audio_configuration =
    audio: dependency_configuration (server_dependencies // { inherit audio; }) { };
  output_types =
    text:
    let
      types = match ".*audio_output [{]\n  type \"([a-z]*)\".*" text;
    in
    if types == null then [ ] else types;
  declared_server = flavor_server {
    media.music = music // {
      server = music.server // {
        adapters.mpd = {
          visualizer = { };
          media_control = true;
        };
      };
    };
    files = { inherit directories; };
  };
  configuration_pattern = ".*[|]g\" [\\]\n *\"(.*)\" > \"[$]runtime_directory/mpd[.]conf\"\n.*";
  flavor_server = applications: instance { inherit applications key; };
  directories.adapter = "xdg_user_dirs";
  music.server = {
    default_server = "mpd";
    adapter = [ "mpd" ];
  };
  server = flavor_server {
    media = { inherit music; };
    files = { inherit directories; };
  };
  inherit (server) interface;
  homes = server.realization.home;
  tunes_server = flavor_server {
    media = { inherit music; };
    files.directories = directories // {
      locations.music = "Tunes";
    };
  };
  chosen_server = instance {
    applications = { };
    alice.applications = {
      media = { inherit music; };
      files = { inherit directories; };
    };
    inherit key;
  };
  configuration = text_configuration { };
  directory_absence = flavor_server { media = { inherit music; }; };
  directory_absence_error =
    user:
    let
      location = "preferences.${user}.flavors.console.applications.media.music.server.adapters.mpd";
      port = "flavors.(flavor).applications.files.directories";
    in
    "${location}: dependency directories needs a node of port ${port} with an adapter";
  service_name = service: service.name;
  session_values = name: cymenixos.linux.field_values [ "session" name ] homes;
  login_services = cymenixos.linux.field_values [
    "session"
    "services"
    "login"
  ] homes;
  settings_errors =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = mpd.settings;
        inherit value;
      }
    );
  wrapper_hooks =
    package:
    filter (name: match ".*(make-.*wrapper-hook|wrap-.*hook).*" name != null) (
      map (input: input.name or "") (package.nativeBuildInputs or [ ])
    );
in
[
  {
    name = "a flavor with mpd as the server of music assembles";
    outcome = server.errors;
    expectation = [ ];
  }
  {
    name = "mpd fills the home of its user and nothing else";
    outcome = attrNames server.realization;
    expectation = [ "home" ];
  }
  {
    name = "mpd installs its program for its user";
    outcome = program_names homes;
    expectation = [ "mpd" ];
  }
  {
    name = "mpd retains its database, its state and its playlists in the home";
    outcome = entry_paths "directories" homes;
    expectation = [
      ".config/mpd"
      ".config/mpd/playlists"
    ];
  }
  {
    name = "mpd starts at the first login of its user";
    outcome = map service_name login_services;
    expectation = [ "mpd" ];
  }
  {
    name = "a declared media control starts the bridge of mpd to MPRIS beside it";
    outcome = map service_name (
      cymenixos.linux.field_values [
        "session"
        "services"
        "login"
      ] declared_server.realization.home
    );
    expectation = [
      "mpd"
      "mpd_mpris"
    ];
  }
  {
    name = "mpd retains its own defaults for the visualizer, the update and the announcement";
    outcome = {
      inherit (text_settings)
        visualizer
        library
        announcement
        media_control
        ;
      fifo = match ".*type +\"fifo\".*" configuration != null;
      update = match ".*auto_update.*" configuration != null;
      zeroconf = match ".*zeroconf_enabled.*" configuration != null;
    };
    expectation = {
      visualizer = null;
      library.update_automation = false;
      announcement = true;
      media_control = false;
      fifo = false;
      update = false;
      zeroconf = false;
    };
  }
  {
    name = "a declared visualizer, update and announcement reach the configuration of mpd";
    outcome =
      let
        text = text_configuration {
          visualizer = { };
          library.update_automation = true;
          announcement = false;
        };
      in
      {
        fifo = match ".*type +\"fifo\".*format \"44100:16:2\".*" text != null;
        update = match ".*auto_update \"yes\".*" text != null;
        zeroconf = match ".*zeroconf_enabled \"no\".*" text != null;
      };
    expectation = {
      fifo = true;
      update = true;
      zeroconf = true;
    };
  }
  {
    name = "a declared visualizer offers no pipe in the interface of mpd";
    outcome = declared_server.interface ? visualizer;
    expectation = false;
  }
  {
    name = "mpd names its socket as the host of every client in the session of its user";
    outcome = session_values "variables";
    expectation = [
      {
        name = "MPD_HOST";
        value = "\${XDG_RUNTIME_DIR}/mpd/socket";
        separator = null;
      }
    ];
  }
  {
    name = "mpd plays the location music of the default directories of the account";
    outcome = interface;
    expectation = {
      default_selection = true;
      library.directory = "Music";
      socket = "\${XDG_RUNTIME_DIR}/mpd/socket";
    };
  }
  {
    name = "mpd plays the location music of the directories of the account";
    outcome = tunes_server.interface.library.directory;
    expectation = "Tunes";
  }
  {
    name = "mpd serves alice where she alone chooses it";
    outcome = {
      inherit (chosen_server) errors;
      inherit (chosen_server.interface) socket;
    };
    expectation = {
      errors = [ ];
      socket = "\${XDG_RUNTIME_DIR}/mpd/socket";
    };
  }
  {
    name = "mpd listens on no address of the network";
    outcome = match ".*bind_to_address \"[0-9].*" configuration;
    expectation = null;
  }
  {
    name = "mpd listens on the socket in the runtime directory of its user";
    outcome =
      match ".*bind_to_address \"@runtime_directory@/mpd/socket\".*" configuration
      != null;
    expectation = true;
  }
  {
    name = "a server of music without directories of the account is an error";
    outcome = map cymenixos.error.description directory_absence.errors;
    expectation = map directory_absence_error [
      "alice"
      "bob"
    ];
  }
  {
    name = "the package of mpd is a derivation, never a text";
    outcome = settings_errors { package = "mpd"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "mpd plays through the first protocol of the audio server alone, so no song plays twice";
    outcome = {
      pulse = match ".*type \"pulse\".*" configuration != null;
      alsa = match ".*type \"alsa\".*" configuration != null;
    };
    expectation = {
      pulse = true;
      alsa = false;
    };
  }
  {
    name = "mpd writes no output for pipewire, a protocol the audio server never states";
    outcome = output_types (audio_configuration {
      protocols = [
        "pipewire"
        "alsa"
      ];
    });
    expectation = [ "alsa" ];
  }
  {
    name = "the protocols of the audio server choose the output of mpd";
    outcome = {
      pulseaudio = output_types (audio_configuration {
        protocols = [
          "pulseaudio"
          "alsa"
        ];
      });
      alsa = output_types (audio_configuration {
        protocols = [ "alsa" ];
      });
      absence = output_types (audio_configuration null);
    };
    expectation = {
      pulseaudio = [ "pulse" ];
      alsa = [ "alsa" ];
      absence = [ ];
    };
  }
  {
    name = "mpd announces itself only where the machine runs a discovery";
    outcome = {
      discovery = match ".*zeroconf_enabled.*" configuration != null;
      absence =
        match ".*zeroconf_enabled \"no\".*" (
          dependency_configuration (server_dependencies // { discovery = null; }) { }
        ) != null;
    };
    expectation = {
      discovery = false;
      absence = true;
    };
  }
  {
    name = "the database, the state, the stickers and the playlists of mpd persist across a boot";
    outcome = cymenixos.linux.field_values [
      "persistence"
      "directories"
    ] homes;
    expectation = [ ".config/mpd" ];
  }
  {
    name = "mpd offers the check of a machine the probe of its server";
    outcome = map (stated_probe: {
      inherit (stated_probe) name expectation;
    }) (cymenixos.linux.field_values [ "probes" ] homes);
    expectation = [
      {
        name = "music_server";
        expectation = "mpd running for alice";
      }
    ];
  }
  {
    name = "mpd runs under its own name, which nixpkgs wraps in no program";
    outcome = wrapper_hooks cymenixos.packages.mpd;
    expectation = [ ];
  }
]
