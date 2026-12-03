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
      applications.chat.clients.gaming_client = {
        adapter = "discord";
        adapters.discord = settings;
      };
      key = "chat.clients.gaming_client";
    };
  default_assembly = client { };
  inherit (default_assembly) contributions interface;
  persistent_paths = contribution.values [
    "persistence"
    "directories"
  ] contributions;
  direct_program =
    desktop:
    let
      outcome = adapter.implementation {
        settings = filling {
          type = adapter.settings;
          value = { };
        };
        dependencies = { inherit desktop; };
      };
    in
    head (contribution.values [ "programs" ] (implementation_values outcome));
  command_line =
    desktop:
    head (match ".*--add-flags '([^']*)'.*" (direct_program desktop).installPhase);
  install_text =
    (head (contribution.values [ "programs" ] contributions)).installPhase;
  text_presence = pattern: match pattern install_text != null;
in
[
  {
    name = "a machine whose flavor names discord assembles without errors";
    outcome = map cymenixos.error.description default_assembly.errors;
    expectation = [ ];
  }
  {
    name = "discord states no argument of its own by default";
    outcome =
      (filling {
        type = adapter.settings;
        value = { };
      }).arguments;
    expectation = [ ];
  }
  {
    name = "discord on a desktop of Wayland runs as a client of Wayland";
    outcome = command_line { display_protocol = "wayland"; };
    expectation =
      "--ozone-platform=wayland --enable-wayland-ime"
      + " --enable-features=WebRTCPipeWireCapturer,WaylandWindowDecorations";
  }
  {
    name = "discord on a desktop of X11 runs on the platform x11";
    outcome = command_line { display_protocol = "x11"; };
    expectation = "--ozone-platform=x11 --enable-features=WebRTCPipeWireCapturer";
  }
  {
    name = "discord without a desktop captures through PipeWire alone";
    outcome = command_line null;
    expectation = "--enable-features=WebRTCPipeWireCapturer";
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
    };
  }
  {
    name = "the discord of its user keeps its arguments and no path of NixOS";
    outcome = {
      nixos_path = text_presence ".*/run/.*";
      arguments = text_presence ".*WebRTCPipeWireCapturer.*";
    };
    expectation = {
      nixos_path = false;
      arguments = true;
    };
  }
]
