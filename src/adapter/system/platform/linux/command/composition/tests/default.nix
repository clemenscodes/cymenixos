{ platform, packages, ... }:
let
  inherit (builtins) attrNames;
  command_composition = import ../. {
    inherit (packages) lib;
    inherit (platform.cymenixos.linux) field_values;
    command_assembly = arguments: arguments;
  };
  card_offer = {
    command = {
      programs = [ "/nix/store/a-card-tool" ];
      variables = [
        {
          name = "CARD_MODULE";
          value = "/nix/store/a-card-module/lib/card.so";
        }
      ];
    };
  };
  elevation_offer = {
    command.variables = [
      {
        name = "ELEVATION_PROGRAM";
        value = "/usr/bin/elevation";
      }
    ];
  };
  silent_offer = {
    programs = [ "/nix/store/a-system-program" ];
  };
  composed_values = command_composition.command_values [
    card_offer
    card_offer
    elevation_offer
    silent_offer
  ];
in
[
  {
    name = "the command takes every program and variable its adapters offer, each once";
    outcome = {
      inherit (composed_values) programs;
      variable_names = attrNames composed_values.variables;
      module = composed_values.variables.CARD_MODULE;
    };
    expectation = {
      programs = [ "/nix/store/a-card-tool" ];
      variable_names = [
        "CARD_MODULE"
        "ELEVATION_PROGRAM"
      ];
      module = "/nix/store/a-card-module/lib/card.so";
    };
  }
  {
    name = "a machine whose adapters offer nothing to the command gets the bare command";
    outcome = command_composition.command [ silent_offer ];
    expectation = {
      programs = [ ];
      variables = { };
    };
  }
]
