{ core, platform }:
let
  inherit (core.module_system) contribution;
  fixture = import ../../../../tests/fixture { inherit core platform; };
  inherit (fixture) implementation_values instance program_names;
  bitwarden =
    platform.tree.nodes."flavors/applications/passwords".adapters.bitwarden;
  console = instance {
    applications.passwords.adapter = "bitwarden";
    key = "passwords";
  };
  graphical = bitwarden.implementation { dependencies.desktop = { }; };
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
]
