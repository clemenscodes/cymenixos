{ platform, ... }:
let
  inherit (builtins) attrNames;
  inherit (platform.cymenixos.linux) command_composition;
  machine = platform.machine (
    platform.configuration {
      directory = ../.;
      self = null;
    }
  );
  root_offers = platform.realization_offers {
    inherit (machine) outcome;
    channel = "root";
    structure = platform.structures.generation.activation_work;
  };
  root_records = root_offers.records;
  record_value = record: record.value;
  command_values = command_composition.command_values (
    map record_value root_records
  );
in
[
  {
    name = "the command machine assembles without a system and without errors";
    outcome = machine.errors;
    expectation = [ ];
  }
  {
    name = "the command machine yields the command cymenixos";
    outcome = machine.command.name;
    expectation = "cymenixos";
  }
  {
    name =
      "the command of the flake takes the module of its card from the adapter of the token,"
      + " its pinentry from the agent of keys and no elevation";
    outcome = attrNames command_values.variables;
    expectation = [
      "PINENTRY_PROGRAM"
      "PKCS11_CLIENT_MODULE"
      "PKCS11_MODULE"
    ];
  }
]
