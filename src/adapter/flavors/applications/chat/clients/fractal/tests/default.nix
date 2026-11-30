{ core, platform }:
let
  inherit (core.module_system) contribution;
  fixture = import ../../../../../tests/fixture { inherit core platform; };
  inherit (fixture) instance program_names;
  default_assembly = instance {
    applications.chat.clients.daily_client.adapter = "fractal";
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
    name = "a flavor with fractal assembles without errors";
    outcome = map core.error.description default_assembly.errors;
    expectation = [ ];
  }
  {
    name = "fractal installs fractal for its user";
    outcome = program_names contributions;
    expectation = [ "fractal" ];
  }
  {
    name = "fractal keeps no directory";
    outcome = persistent_paths;
    expectation = [ ];
  }
  {
    name = "fractal names its command, desktop entry and links";
    outcome = interface;
    expectation = {
      command = "fractal";
      desktop_entry = "org.gnome.Fractal.desktop";
      media_types = [ ];
    };
  }
]
