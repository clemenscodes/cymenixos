{ cymenixos, platform }:
let
  inherit (cymenixos) contribution;
  fixture = import ../../../../../tests/fixture { inherit cymenixos platform; };
  inherit (fixture) instance program_names;
  default_assembly = instance {
    applications.chat.clients.adapter = [ "fractal" ];
    key = "chat.clients.adapters.fractal";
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
    outcome = map cymenixos.error.description default_assembly.errors;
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
    expectation.application = {
      command = "fractal";
      desktop_entry = "org.gnome.Fractal.desktop";
      window_class = "org.gnome.Fractal";
      media_types = [ ];
    };
  }
  {
    name = "the package of fractal is the program of its user";
    outcome =
      program_names
        (instance {
          applications.chat.clients = {
            adapter = [ "fractal" ];
            adapters.fractal.package = cymenixos.packages.element-desktop;
          };
          key = "chat.clients.adapters.fractal";
        }).contributions;
    expectation = [ "element-desktop" ];
  }
]
