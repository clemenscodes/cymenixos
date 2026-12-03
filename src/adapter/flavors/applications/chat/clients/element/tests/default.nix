{ cymenixos, platform }:
let
  inherit (cymenixos) contribution;
  inherit (builtins) head match;
  fixture = import ../../../../../tests/fixture { inherit cymenixos platform; };
  inherit (fixture) implementation_values instance program_names;
  adapter =
    cymenixos.tree.nodes."flavors/applications/chat/clients".adapters.element;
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
    match wayland_pattern (program.installPhase or "") != null;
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
    outcome = map cymenixos.error.description default_assembly.errors;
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
    expectation.application = {
      command = "element-desktop";
      desktop_entry = "element-desktop.desktop";
      media_types = [
        "x-scheme-handler/element"
        "x-scheme-handler/io.element.desktop"
      ];
    };
  }
  {
    name = "element on a desktop of Wayland runs as a client of Wayland";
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
