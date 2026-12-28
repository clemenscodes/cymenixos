{
  cymenixos,
  fixture,
}:
let
  inherit (fixture) instance program_names;
  default_assembly = instance {
    applications.chat.clients.adapter = [ "fractal" ];
    key = "chat.clients.adapters.fractal";
  };
  inherit (default_assembly) interface;
  homes = default_assembly.realization.home;
  persistent_paths = cymenixos.linux.field_values [
    "persistence"
    "directories"
  ] homes;
in
[
  {
    name = "a flavor with fractal assembles without errors";
    outcome = map cymenixos.error.description default_assembly.errors;
    expectation = [ ];
  }
  {
    name = "fractal installs fractal for its user";
    outcome = program_names homes;
    expectation = [ "fractal" ];
  }
  {
    name = "fractal retains no directory";
    outcome = persistent_paths;
    expectation = [ ];
  }
  {
    name = "fractal names its command, desktop entry and links";
    outcome = interface;
    expectation = {
      aliases = { };
      application = {
        command = "fractal";
        media_types = [ ];
      };
    };
  }
  {
    name = "fractal offers Linux its desktop entry and the class of its window";
    outcome = default_assembly.realization.applications;
    expectation = [
      {
        command = "fractal";
        desktop_entry = "org.gnome.Fractal.desktop";
        window_class = "org.gnome.Fractal";
      }
    ];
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
        }).realization.home;
    expectation = [ "element-desktop" ];
  }
]
