{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    contribution
    packages
    ports
    structure
    type
    ;
  inherit (builtins) readFile replaceStrings;
  inherit (packages)
    coreutils
    gnused
    mpd-mpris
    writeShellApplication
    writeText
    ;
  inherit (ports) preferences;
  inherit (structure) field;
  inherit (cymenixos.process) invocation;
  data_directory = ".config/mpd";
  template = readFile ./foreign_code/mpd.conf;
  library_placeholders = [ "@music_directory@" ];
  configuration_file =
    library_directory:
    let
      text = replaceStrings library_placeholders [ library_directory ] template;
    in
    writeText "mpd.conf" text;
  server_program =
    package: configuration:
    writeShellApplication {
      name = "music-server";
      runtimeInputs = [
        coreutils
        gnused
        package
      ];
      text = ''
        runtime_directory="$XDG_RUNTIME_DIR/mpd"
        mkdir --parents "$runtime_directory"
        sed \
          --expression "s|@home@|$HOME|g" \
          --expression "s|@account_name@|$(id --user --name)|g" \
          --expression "s|@runtime_directory@|$XDG_RUNTIME_DIR|g" \
          "${configuration}" > "$runtime_directory/mpd.conf"
        exec mpd --no-daemon "$runtime_directory/mpd.conf"
      '';
    };
  bridge_invocation = invocation "${mpd-mpris}/bin/mpd-mpris" [
    "-no-instance"
  ];
in
adapter {
  port = ports.flavors.applications.media.music.server;
  name = "mpd";
  receivers = [ preferences ];
  settings = structure "mpd" {
    package = field type.derivation { default = packages.mpd; };
  };
  implementation =
    {
      settings,
      dependencies,
      node,
      entries,
      ...
    }:
    let
      inherit (settings) package;
      library_directory = dependencies.directories.paths.music;
      socket = "\${XDG_RUNTIME_DIR}/mpd/socket";
      configuration = configuration_file library_directory;
      server = server_program package configuration;
      server_invocation = invocation "${server}/bin/music-server" [ ];
    in
    {
      interface = {
        default = node.default_server == entries.adapter;
        library.directory = library_directory;
        inherit socket;
        visualizer.pipe = "$HOME/${data_directory}/fifo";
      };
      contributions = [
        (contribution preferences {
          programs = [ package ];
          directories = [
            { path = data_directory; }
            { path = "${data_directory}/playlists"; }
          ];
          persistence.directories = [ data_directory ];
          session = {
            variables = [
              {
                name = "MPD_HOST";
                value = socket;
              }
            ];
            services.login = [
              {
                name = "mpd";
                invocation = server_invocation;
              }
              {
                name = "mpd_mpris";
                invocation = bridge_invocation;
              }
            ];
          };
        })
      ];
    };
}
