{ core, platform }:
let
  inherit (builtins) head match;
  inherit (core.module_system) contribution filling;
  fixture = import ../../../../../tests/fixture { inherit core platform; };
  inherit (fixture) instance program_names;
  client_node = platform.tree.nodes."flavors/applications/chat/clients";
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
  argument_presence =
    settings:
    let
      program = head (
        contribution.values [ "programs" ] (client settings).contributions
      );
    in
    match ".*--enable-features=UseOzonePlatform.*" program.installPhase != null;
  install_text =
    (head (contribution.values [ "programs" ] contributions)).installPhase;
  text_presence = pattern: match pattern install_text != null;
in
[
  {
    name = "a machine whose flavor names discord assembles without errors";
    outcome = map core.error.description default_assembly.errors;
    expectation = [ ];
  }
  {
    name = "discord starts on wayland with one switch of features by default";
    outcome =
      (filling {
        type = adapter.settings;
        value = { };
      }).arguments;
    expectation = [
      "--ozone-platform=wayland"
      "--enable-features=UseOzonePlatform,WebRTCPipeWireCapturer"
    ];
  }
  {
    name = "the arguments of discord reach its program, and none where left out";
    outcome = {
      default_arguments = argument_presence { };
      argument_absence = argument_presence { arguments = [ ]; };
    };
    expectation = {
      default_arguments = true;
      argument_absence = false;
    };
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
    expectation = {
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
