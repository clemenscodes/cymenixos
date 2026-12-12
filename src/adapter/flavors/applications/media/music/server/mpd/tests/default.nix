{ cymenixos, platform }:
let
  inherit (cymenixos) contribution filling type;
  inherit (builtins) head match;
  fixture = import ../../../../../../tests/fixture {
    inherit cymenixos platform;
  };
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
  text_services =
    let
      outcome = text_mpd.implementation {
        node.default_server = null;
        settings = text_settings;
        entries.adapter = "mpd";
        dependencies.directories.paths.music = "Music";
      };
    in
    contribution.values [
      "session"
      "services"
      "login"
    ] (fixture.implementation_values outcome);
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
  inherit (server) contributions interface;
  tunes_server = flavor_server {
    media = { inherit music; };
    files.directories = directories // {
      places.music = "Tunes";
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
  receiver_path = record: record.receiver_path;
  configuration =
    let
      service = head text_services;
    in
    head (match configuration_pattern service.invocation.program);
  directory_absence = flavor_server { media = { inherit music; }; };
  directory_absence_error =
    user:
    let
      place = "preferences.${user}.flavors.console.applications.media.music.server.adapters.mpd";
      port = "flavors.(flavor).applications.files.directories";
    in
    "${place}: dependency directories needs a node of port ${port} with an adapter";
  service_name = service: service.name;
  session_values = name: contribution.values [ "session" name ] contributions;
  login_services = contribution.values [
    "session"
    "services"
    "login"
  ] contributions;
  settings_errors =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = mpd.settings;
        inherit value;
      }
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
    outcome = map receiver_path server.records;
    expectation = [ [ "preferences" ] ];
  }
  {
    name = "mpd installs its program for its user";
    outcome = program_names contributions;
    expectation = [ "mpd" ];
  }
  {
    name = "mpd keeps its database, its state and its playlists in the home";
    outcome = entry_paths "directories" contributions;
    expectation = [
      ".config/mpd"
      ".config/mpd/playlists"
    ];
  }
  {
    name = "mpd and its bridge to MPRIS start at the first login of its user";
    outcome = map service_name login_services;
    expectation = [
      "mpd"
      "mpd_mpris"
    ];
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
    name = "mpd plays the place music of the default directories of the person";
    outcome = interface;
    expectation = {
      default = true;
      library.directory = "Music";
      socket = "\${XDG_RUNTIME_DIR}/mpd/socket";
      visualizer.pipe = "$HOME/.config/mpd/fifo";
    };
  }
  {
    name = "mpd plays the place music of the directories of the person";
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
    name = "a server of music without directories of the person is an error";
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
    name = "mpd plays through PipeWire alone, so no song plays twice";
    outcome = {
      pipewire = match ".*type \"pipewire\".*" configuration != null;
      pulse = match ".*type \"pulse\".*" configuration != null;
    };
    expectation = {
      pipewire = true;
      pulse = false;
    };
  }
  {
    name = "the database, the state, the stickers and the playlists of mpd persist across a boot";
    outcome = contribution.values [
      "persistence"
      "directories"
    ] contributions;
    expectation = [ ".config/mpd" ];
  }
]
