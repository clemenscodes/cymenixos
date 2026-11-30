{ core, platform }:
let
  inherit (core.module_system) contribution;
  fixture = import ../../../../../tests/fixture { inherit core platform; };
  inherit (fixture) instance program_names;
  default_assembly = instance {
    applications.chat.clients.daily_client.adapter = "teams_for_linux";
    key = "chat.clients.daily_client";
  };
  inherit (default_assembly) contributions interface;
  persistent_paths = contribution.values [
    "persistence"
    "directories"
  ] contributions;
in
[
  {
    name = "a flavor with teams_for_linux assembles without errors";
    outcome = map core.error.description default_assembly.errors;
    expectation = [ ];
  }
  {
    name = "teams_for_linux installs teams-for-linux for its user";
    outcome = program_names contributions;
    expectation = [ "teams-for-linux" ];
  }
  {
    name = "teams_for_linux keeps its configuration";
    outcome = persistent_paths;
    expectation = [ ".config/teams-for-linux" ];
  }
  {
    name = "teams_for_linux names its command, desktop entry and links";
    outcome = interface;
    expectation = {
      command = "teams-for-linux";
      desktop_entry = "teams-for-linux.desktop";
      media_types = [ "x-scheme-handler/msteams" ];
    };
  }
]
