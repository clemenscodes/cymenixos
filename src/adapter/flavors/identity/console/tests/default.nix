{ cymenixos, ... }:
let
  inherit (cymenixos) type;
  console = import ../. { inherit cymenixos; };
  errors =
    value:
    map (entry: entry.variant) (
      type.errors {
        type = console.settings;
        inherit value;
      }
    );
in
[
  {
    name = "the console is an option of the flavor";
    outcome = console.presence.name;
    expectation = "option";
  }
  {
    name = "replacing the console costs an activation";
    outcome = console.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "a keyboard with a layout conforms";
    outcome = errors { keyboard.layout = "de"; };
    expectation = [ ];
  }
  {
    name = "a console without its keyboard misses a field";
    outcome = errors { };
    expectation = [ "field_absence" ];
  }
  {
    name = "a keyboard without its layout misses a field";
    outcome = errors { keyboard = { }; };
    expectation = [ "field_absence" ];
  }
  {
    name = "a layout that is a number is no text";
    outcome = errors { keyboard.layout = 1; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a keyboard setting the console does not declare is refused";
    outcome = errors {
      keyboard = {
        layout = "de";
        variant = "nodeadkeys";
      };
    };
    expectation = [ "field_excess" ];
  }
]
