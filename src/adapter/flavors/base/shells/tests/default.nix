{ cymenixos, ... }:
let
  inherit (cymenixos) filling type;
  shells = import ../. { inherit cymenixos; };
  errors =
    value:
    map (entry: entry.variant) (
      type.errors {
        type = shells.settings;
        inherit value;
      }
    );
in
[
  {
    name = "the shells are an option of the flavor";
    outcome = shells.presence.name;
    expectation = "option";
  }
  {
    name = "replacing a shell costs an activation";
    outcome = shells.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "a shell has the entry name shell";
    outcome = shells.entry;
    expectation = "shell";
  }
  {
    name = "a shell leaves its program directories empty by default";
    outcome =
      (filling {
        type = shells.settings;
        value = { };
      }).program_directories;
    expectation = [ ];
  }
  {
    name = "a list of program directories conforms";
    outcome = errors { program_directories = [ "/opt/bin" ]; };
    expectation = [ ];
  }
  {
    name = "a program directory that is a number is no text";
    outcome = errors { program_directories = [ 1 ]; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a setting the shell does not declare is refused";
    outcome = errors { history = 10; };
    expectation = [ "field_excess" ];
  }
]
