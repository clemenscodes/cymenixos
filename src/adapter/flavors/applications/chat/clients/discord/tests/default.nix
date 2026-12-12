{ cymenixos, platform }:
let
  inherit (cymenixos) contribution filling;
  inherit (builtins) head match;
  fixture = import ../../../../../tests/fixture { inherit cymenixos platform; };
  inherit (fixture) implementation_values instance program_names;
  client_node = cymenixos.tree.nodes."flavors/applications/chat/clients";
  adapter = client_node.adapters.discord;
  client =
    settings:
    instance {
      applications.chat.clients = {
        adapter = [ "discord" ];
        adapters.discord = settings;
      };
      key = "chat.clients.adapters.discord";
    };
  default_assembly = client { };
  inherit (default_assembly) contributions interface;
  persistent_paths = contribution.values [
    "persistence"
    "directories"
  ] contributions;
  filled_settings =
    value:
    filling {
      type = adapter.settings;
      inherit value;
    };
  capture_settings.command_line.features.activations = [
    "WebRTCPipeWireCapturer"
  ];
  port_node =
    value:
    filling {
      type = cymenixos.tree.ports.flavors.applications.chat.clients.settings;
      inherit value;
    };
  concern_program =
    {
      value ? { },
      desktop ? null,
      theme ? null,
      region ? null,
      node ? { },
    }:
    let
      outcome = adapter.implementation {
        node = port_node node;
        settings = filled_settings value;
        dependencies = { inherit desktop theme region; };
      };
    in
    head (contribution.values [ "programs" ] (implementation_values outcome));
  flag_pattern = ".*--add-flags '?([^\"'\n][^'\n]*)'?\n.*";
  flag_text = captures: if captures == null then "" else head captures;
  concern_command_line =
    arguments:
    flag_text (match flag_pattern (concern_program arguments).installPhase);
  command_line = value: desktop: concern_command_line { inherit value desktop; };
  dark_theme.mode = "dark_mode";
  german_region.language.tag = "de-DE";
  install_text =
    (head (
      contribution.values [ "programs" ] (client capture_settings).contributions
    )).installPhase;
  text_presence = pattern: match pattern install_text != null;
in
[
  {
    name = "a machine whose flavor names discord assembles without errors";
    outcome = map cymenixos.error.description default_assembly.errors;
    expectation = [ ];
  }
  {
    name = "discord states no argument and no feature of its own by default";
    outcome = (filled_settings { }).command_line;
    expectation = {
      arguments = [ ];
      features = {
        activations = [ ];
        deactivations = [ ];
      };
    };
  }
  {
    name = "discord on a desktop of Wayland runs as a client of Wayland";
    outcome = command_line { } { display_protocol = "wayland"; };
    expectation =
      "--ozone-platform=wayland --enable-wayland-ime"
      + " --enable-features=WaylandWindowDecorations";
  }
  {
    name = "discord names every feature it turns on in one switch";
    outcome = command_line capture_settings { display_protocol = "wayland"; };
    expectation =
      "--ozone-platform=wayland --enable-wayland-ime"
      + " --enable-features=WebRTCPipeWireCapturer,WaylandWindowDecorations";
  }
  {
    name = "discord on a desktop of X11 runs on the platform x11";
    outcome = command_line capture_settings { display_protocol = "x11"; };
    expectation = "--ozone-platform=x11 --enable-features=WebRTCPipeWireCapturer";
  }
  {
    name = "discord without a desktop turns on its features alone";
    outcome = command_line capture_settings null;
    expectation = "--enable-features=WebRTCPipeWireCapturer";
  }
  {
    name = "the arguments and the features discord turns off reach its command line";
    outcome = command_line {
      command_line = {
        arguments = [ "--start-minimized" ];
        features.deactivations = [ "MediaSessionService" ];
      };
    } null;
    expectation = "--start-minimized --disable-features=MediaSessionService";
  }
  {
    name = "a dark theme of its user makes discord dark";
    outcome = concern_command_line { theme = dark_theme; };
    expectation = "--force-dark-mode";
  }
  {
    name = "a light mode in the exception of the theme keeps discord light";
    outcome = concern_command_line {
      theme = dark_theme;
      node.appearance.theme.mode = "light_mode";
    };
    expectation = "";
  }
  {
    name = "an absence of the theme in its exception keeps the look of discord";
    outcome = concern_command_line {
      theme = dark_theme;
      node.appearance.theme.presence = "absence";
    };
    expectation = "";
  }
  {
    name = "the region of its user decides the language of discord";
    outcome = concern_command_line { region = german_region; };
    expectation = "--lang=de-DE";
  }
  {
    name = "an absence of the region in its exception keeps the language of discord";
    outcome = concern_command_line {
      region = german_region;
      node.region.presence = "absence";
    };
    expectation = "";
  }
  {
    name = "discord installs discord for its user";
    outcome = program_names contributions;
    expectation = [ "discord" ];
  }
  {
    name = "discord keeps its configuration";
    outcome = persistent_paths;
    expectation = [ ".config/discord" ];
  }
  {
    name = "discord names its command, its desktop entry and its links";
    outcome = interface;
    expectation.application = {
      command = "discord";
      desktop_entry = "discord.desktop";
      media_types = [ "x-scheme-handler/discord" ];
      window_class = null;
    };
  }
  {
    name = "the discord of its user keeps its features and no path of NixOS";
    outcome = {
      nixos_path = text_presence ".*/run/.*";
      features = text_presence ".*WebRTCPipeWireCapturer.*";
    };
    expectation = {
      nixos_path = false;
      features = true;
    };
  }
]
