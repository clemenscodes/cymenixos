{ core, platform }:
let
  inherit (builtins)
    head
    match
    readFile
    storeDir
    ;
  inherit (core.module_system) contribution type;
  fixture = import ../../../../../../tests/fixture { inherit core platform; };
  inherit (fixture) instance program_names entry_paths;
  mpd =
    platform.tree.nodes."flavors/applications/media/music/server".adapters.mpd;
  key = "media.music.server";
  flavor_server = applications: instance { inherit applications key; };
  directories.adapter = "xdg_user_dirs";
  server = flavor_server {
    media.music.server.adapter = "mpd";
    files = { inherit directories; };
  };
  inherit (server) contributions interface;
  tunes_server = flavor_server {
    media.music.server.adapter = "mpd";
    files.directories = directories // {
      places.music = "Tunes";
    };
  };
  chosen_server = instance {
    applications = { };
    alice.applications = {
      media.music.server.adapter = "mpd";
      files = { inherit directories; };
    };
    inherit key;
  };
  receiver_path = record: record.receiver_path;
  configuration =
    let
      service = head login_services;
    in
    head (
      match ".*(${storeDir}/[^\"]*-mpd[.]conf).*" (
        readFile service.invocation.program
      )
    );
  directory_absence = flavor_server { media.music.server.adapter = "mpd"; };
  directory_absence_error =
    user:
    let
      place = "preferences.${user}.flavors.console.applications.media.music.server";
      port = "flavors.(flavor).applications.files.directories";
      absence = "with an adapter, and the configuration states none";
    in
    "${place}: the dependency directories needs a node of the port ${port} ${absence}";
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
    outcome = match ".*bind_to_address \"[0-9].*" (readFile configuration);
    expectation = null;
  }
  {
    name = "mpd listens on the socket in the runtime directory of its user";
    outcome =
      match ".*bind_to_address \"@runtime_directory@/mpd/socket\".*" (
        readFile configuration
      ) != null;
    expectation = true;
  }
  {
    name = "a server of music without directories of the person is an error";
    outcome = map core.error.description directory_absence.errors;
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
]
