{ cymenixos, ... }:
let
  inherit (cymenixos) settings;
  constructors = import ../. { inherit (cymenixos) tree error; };
  arguments = {
    inherit cymenixos;
  };
  resolved = directory: constructors.resolution arguments directory;
  machine = resolved ./machine;
  mismatch = resolved ./mismatch;
  plain_flavors = constructors.resolution arguments (
    constructors.machine { flavors = { }; }
  );
  error_place = entry: { inherit (entry) variant path; };
in
[
  {
    name = "the settings of a port name the port they fill";
    outcome = removeAttrs (settings.flavors.startup.kernel { adapter = "linux"; }) [
      "value"
    ];
    expectation = {
      configuration_kind = "settings";
      identifier = "flavors/startup/kernel";
    };
  }
  {
    name = "a machine of files resolves to its configuration, every file called with cymenixos";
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
