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
    outcome = shells.adapters.name;
    expectation = "multiple";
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
    name = "a shell receives the names of the variables that name its terminal, none by default";
    outcome = {
      filled_variables =
        (filling {
          type = cymenixos.linux.structures.channels.shells;
          value = { };
        }).terminal_variables;
      numeral_errors = map (entry: entry.variant) (
        type.errors {
          type = cymenixos.linux.structures.channels.shells;
          value.terminal_variables = [ 1 ];
        }
      );
    };
    expectation = {
      filled_variables = [ ];
      numeral_errors = [ "type_mismatch" ];
    };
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
    name = "a shell reads the prompt of the flavor and retains it by default";
    outcome = {
      dependency = shells.dependencies.prompt.element.port.key;
      inherit
        (filling {
          type = shells.settings;
          value = { };
        })
        prompt
        ;
    };
    expectation = {
      dependency = "flavors.(flavor).session.shell.prompt";
      prompt = true;
    };
  }
  {
    name = "the prompt of a shell is switched by a boolean, never a presence";
    outcome = errors { prompt.presence = "absence"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a setting the shell does not declare is refused";
    outcome = errors { history = 10; };
    expectation = [ "field_excess" ];
  }
]
