{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    packages
    ports
    structure
    type
    ;
  inherit (builtins) hasAttr readFile replaceStrings;
  inherit (packages)
    coreutils
    gnused
    lib
    mpd-mpris
    procps
    writeShellApplication
    writeText
    ;
  inherit (lib)
    escapeShellArg
    findFirst
    optional
    optionalString
    ;
  inherit (structure) field option_field;
  inherit (cymenixos.process) invocation;
  visualizer = structure "mpd visualizer" {
    format = field type.text { default = "44100:16:2"; };
  };
  library = structure "mpd library" {
    update_automation = field type.boolean { default = false; };
  };
  data_directory = ".config/mpd";
  template = readFile ./foreign_code/mpd.conf;
  visualizer_template = readFile ./foreign_code/visualizer.conf;
  output_template = readFile ./foreign_code/output.conf;
  outputs = {
    pulseaudio = {
      type = "pulse";
      name = "PulseAudio";
    };
    alsa = {
      type = "alsa";
      name = "ALSA";
    };
    jack = {
      type = "jack";
      name = "JACK";
    };
  };
  output_presence = protocol: hasAttr protocol outputs;
  output_text =
    audio:
    let
      protocols = if audio == null then [ ] else audio.protocols;
      protocol = findFirst output_presence null protocols;
      output = outputs.${protocol};
    in
    optionalString (protocol != null) (
      replaceStrings [ "@type@" "@name@" ] [ output.type output.name ] output_template
    );
  configuration_file =
    library_directory: settings: dependencies:
    let
      library_text =
        replaceStrings [ "@music_directory@" ] [ library_directory ]
          template;
      visualizer_text = optionalString (settings.visualizer != null) (
        replaceStrings [ "@format@" ] [ settings.visualizer.format ] visualizer_template
      );
      update_text = optionalString settings.library.update_automation "auto_update \"yes\"\n";
      announcement_presence = settings.announcement && dependencies.discovery != null;
      announcement_text = optionalString (
        !announcement_presence
      ) "zeroconf_enabled \"no\"\n";
    in
    writeText "mpd.conf" (
      library_text
      + output_text dependencies.audio
      + visualizer_text
      + update_text
      + announcement_text
    );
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
  bridge_service = {
    name = "mpd_mpris";
    invocation = invocation "${mpd-mpris}/bin/mpd-mpris" [ "-no-instance" ];
  };
  server_probe =
    account:
    let
      program = writeShellApplication {
        name = "mpd-probe";
        runtimeInputs = [ procps ];
        text = ''
          pgrep --quiet --uid ${escapeShellArg account} --exact mpd
        '';
      };
    in
    {
      name = "music_server";
      invocation = invocation "${program}/bin/mpd-probe" [ ];
      expectation = "mpd running for ${account}";
    };
in
adapter {
  port = ports.flavors.applications.media.music.server;
  name = "mpd";
  dependencies.directories = type.adapter ports.flavors.applications.files.directories;
  realizations = [ "home" ];
  kernel_interfaces = [ "linux" ];
  settings = structure "mpd" {
    package = field type.derivation { default = packages.mpd; };
    visualizer = option_field visualizer;
    library = field library { default = { }; };
    announcement = field type.boolean { default = true; };
    media_control = field type.boolean { default = false; };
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
      configuration = configuration_file library_directory settings dependencies;
      server = server_program package configuration;
      server_invocation = invocation "${server}/bin/music-server" [ ];
      bridge_services = optional settings.media_control bridge_service;
    in
    {
      interface = {
        default_selection = node.default_server == entries.adapter;
        library.directory = library_directory;
        inherit socket;
      };
      interface.realization = {
        home = [
          {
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
              ]
              ++ bridge_services;
            };
            probes = [ (server_probe entries.user) ];
          }
        ];
      };
    };
}
