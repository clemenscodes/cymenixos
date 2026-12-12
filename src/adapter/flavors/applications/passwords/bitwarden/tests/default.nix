{ cymenixos, platform }:
let
  inherit (cymenixos) contribution filling;
  inherit (builtins) head match;
  fixture = import ../../../../tests/fixture { inherit cymenixos platform; };
  inherit (fixture) implementation_values instance program_names;
  bitwarden =
    cymenixos.tree.nodes."flavors/applications/passwords".adapters.bitwarden;
  console = instance {
    applications.passwords.adapter = [ "bitwarden" ];
    key = "passwords.adapters.bitwarden";
  };
  declared_console = instance {
    applications.passwords = {
      adapter = [ "bitwarden" ];
      adapters.bitwarden.packages.command_line = cymenixos.packages.hello;
    };
    key = "passwords.adapters.bitwarden";
  };
  settings = filling {
    type = bitwarden.settings;
    value = { };
  };
  desktop_outcome =
    display_protocol:
    bitwarden.implementation {
      inherit settings;
      dependencies.desktop = { inherit display_protocol; };
    };
  graphical = desktop_outcome "wayland";
  wayland_pattern =
    ".*--ozone-platform=wayland --enable-wayland-ime "
    + "--enable-features=WaylandWindowDecorations.*";
  wayland_presence =
    outcome:
    let
      program = head (
        contribution.values [ "programs" ] (implementation_values outcome)
      );
    in
    match wayland_pattern (program.buildCommand or "") != null;
in
[
  {
    name = "a machine with the manager of passwords bitwarden assembles";
    outcome = console.errors;
    expectation = [ ];
  }
  {
    name = "a person without a desktop has the client of the command line";
    outcome = program_names console.contributions;
    expectation = [ "bitwarden-cli" ];
  }
  {
    name = "the declared package of the command line reaches the person";
    outcome = program_names declared_console.contributions;
    expectation = [ "hello" ];
  }
  {
    name = "a person with a desktop has the desktop client";
    outcome = program_names (implementation_values graphical);
    expectation = [ "bitwarden-desktop" ];
  }
  {
    name = "the vault of bitwarden persists across starts";
    outcome = contribution.values [
      "persistence"
      "directories"
    ] console.contributions;
    expectation = [ ".config/Bitwarden" ];
  }
  {
    name = "the desktop client on a desktop of Wayland runs as a client of Wayland";
    outcome = {
      wayland = wayland_presence graphical;
      x11 = wayland_presence (desktop_outcome "x11");
    };
    expectation = {
      wayland = true;
      x11 = false;
    };
  }
]
