{ cymenixos, ... }:
let
  constructors = import ../. { inherit (cymenixos) tree error; };
  arguments.cymenixos.lib.x86_64-linux = { inherit (constructors) ports; };
  resolved = directory: constructors.resolution arguments directory;
  machine = resolved ./machine;
  mismatch = resolved ./mismatch;
  plain_flavors = constructors.resolution arguments (
    constructors.ports { flavors = { }; }
  );
  omission = resolved ./omission;
  error_place = entry: { inherit (entry) variant path; };
in
[
  {
    name = "the settings of a port name the port they fill";
    outcome =
      removeAttrs (constructors.ports.flavors.startup.kernel { adapter = "linux"; })
        [
          "value"
        ];
    expectation = {
      configuration_kind = "port";
      identifier = "flavors/startup/kernel";
    };
  }
  {
    name = "a machine of files resolves to its configuration, each file given the flake";
    outcome = machine;
    expectation = {
      configuration.flavors = {
        default_flavor = "console";
        console.startup.kernel = {
          adapter = "linux";
          parameters = [ "quiet" ];
        };
      };
      errors = [ ];
    };
  }
  {
    name = "a file that states the settings of another port than its place is an error";
    outcome = map error_place mismatch.errors;
    expectation = [
      {
        variant = "type_mismatch";
        path = [
          "flavors"
          "console"
          "startup"
          "kernel"
        ];
      }
    ];
  }
  {
    name = "a file that states inclusion false leaves its node out, as if it were absent";
    outcome = omission;
    expectation = {
      configuration.flavors = {
        default_flavor = "console";
        console.startup.kernel = {
          adapter = "linux";
          parameters = [ "quiet" ];
        };
      };
      errors = [ ];
    };
  }
  {
    name = "a child that no constructor of cymenixos made is an error";
    outcome = map error_place plain_flavors.errors;
    expectation = [
      {
        variant = "type_mismatch";
        path = [ "flavors" ];
      }
    ];
  }
]
