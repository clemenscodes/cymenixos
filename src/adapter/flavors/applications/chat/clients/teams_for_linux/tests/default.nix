{ cymenixos, platform }:
let
  inherit (cymenixos) contribution;
  inherit (builtins) head match;
  fixture = import ../../../../../tests/fixture { inherit cymenixos platform; };
  inherit (fixture) implementation_values instance program_names;
  adapter =
    cymenixos.tree.nodes."flavors/applications/chat/clients".adapters.teams_for_linux;
  wayland_pattern =
    ".*--ozone-platform=wayland --enable-wayland-ime "
    + "--enable-features=WaylandWindowDecorations.*";
  wayland_presence =
    desktop:
    let
      outcome = adapter.implementation { dependencies = { inherit desktop; }; };
      program = head (
        contribution.values [ "programs" ] (implementation_values outcome)
      );
    in
    match wayland_pattern (program.buildCommand or "") != null;
  default_assembly = instance {
    applications.chat.clients.adapter = [ "teams_for_linux" ];
    key = "chat.clients.adapters.teams_for_linux";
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
    outcome = map cymenixos.error.description default_assembly.errors;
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
    expectation.application = {
      command = "teams-for-linux";
      desktop_entry = "teams-for-linux.desktop";
      media_types = [ "x-scheme-handler/msteams" ];
    };
  }
  {
    name = "teams_for_linux on a desktop of Wayland runs as a client of Wayland";
    outcome = {
      wayland = wayland_presence { display_protocol = "wayland"; };
      x11 = wayland_presence { display_protocol = "x11"; };
      desktop_absence = wayland_presence null;
    };
    expectation = {
      wayland = true;
      x11 = false;
      desktop_absence = false;
    };
  }
]
