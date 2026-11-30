{ core, platform }:
let
  inherit (core.module_system) contribution;
  fixture = import ../../../../../tests/fixture { inherit core platform; };
  inherit (fixture) instance program_names;
  default_assembly = instance {
    applications.chat.clients.daily_client.adapter = "element";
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
    name = "a flavor with element assembles without errors";
    outcome = map core.error.description default_assembly.errors;
    expectation = [ ];
  }
  {
    name = "element installs element-desktop for its user";
    outcome = program_names contributions;
    expectation = [ "element-desktop" ];
  }
  {
    name = "element keeps its configuration";
    outcome = persistent_paths;
    expectation = [ ".config/Element" ];
  }
  {
    name = "element names its command, desktop entry and links";
    outcome = interface;
    expectation = {
      command = "element-desktop";
      desktop_entry = "element-desktop.desktop";
      media_types = [
        "x-scheme-handler/element"
        "x-scheme-handler/io.element.desktop"
      ];
    };
  }
]
