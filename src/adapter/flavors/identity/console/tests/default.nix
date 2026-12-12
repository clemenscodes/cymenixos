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
  filled_keyboard =
    (cymenixos.filling {
      type = console.settings;
      value = { };
    }).keyboard;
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
    name = "the console reads the keyboard of every user of the flavor";
    outcome = console.dependencies.keyboard.variant;
    expectation = "map";
  }
  {
    name = "a console states no exception of the keyboard by default";
    outcome = errors { };
    expectation = [ ];
  }
  {
    name = "a keyboard of the console states nothing by default, so it follows the keyboard";
    outcome = {
      inherit (filled_keyboard)
        presence
        model
        layout
        variant
        options
        ;
    };
    expectation = {
      presence = null;
      model = null;
      layout = null;
      variant = null;
      options = null;
    };
  }
  {
    name = "a layout of the console alone conforms";
    outcome = errors { keyboard.layout = "de"; };
    expectation = [ ];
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
        size = 300;
      };
    };
    expectation = [ "field_excess" ];
  }
  {
    name = "a model, a variant and options of the keyboard conform";
    outcome = errors {
      keyboard = {
        model = "pc105";
        layout = "de";
        variant = "nodeadkeys";
        options = [ "ctrl:nocaps" ];
      };
    };
    expectation = [ ];
  }
  {
    name = "a console declines the keyboard of the flavor by its absence";
    outcome = errors { keyboard.presence = "absence"; };
    expectation = [ ];
  }
]
