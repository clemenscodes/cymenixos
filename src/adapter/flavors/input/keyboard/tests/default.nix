{ cymenixos, ... }:
let
  inherit (cymenixos)
    filling
    type
    ;
  keyboard = import ../. { inherit cymenixos; };
  error_variant = stated_error: stated_error.variant;
  errors =
    structure: value:
    map error_variant (
      type.errors {
        type = structure;
        inherit value;
      }
    );
  marker_name = marker: marker.name;
  filled_settings = filling {
    type = keyboard.settings;
    value.layout = "us";
  };
in
[
  {
    name = "the keyboard of a flavor is an option";
    outcome = keyboard.adapters.name;
    expectation = "optional";
  }
  {
    name = "replacing the adapter of the keyboard costs an activation";
    outcome = keyboard.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the keyboard is a role of a user";
    outcome = map marker_name keyboard.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "a keyboard states no model, variant, option or repetition by default";
    outcome = {
      inherit (filled_settings)
        model
        variant
        options
        repetition
        ;
    };
    expectation = {
      model = null;
      variant = null;
      options = [ ];
      repetition = null;
    };
  }
  {
    name = "a keyboard states no style of key bindings by default";
    outcome = filled_settings.bindings.style;
    expectation = null;
  }
  {
    name = "a keyboard states the style of the key bindings of vim";
    outcome = errors keyboard.settings {
      layout = "us";
      bindings.style = "vim_style";
    };
    expectation = [ ];
  }
  {
    name = "a style of key bindings the keyboard does not know is refused";
    outcome = errors keyboard.settings {
      layout = "us";
      bindings.style = "vim";
    };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a keyboard without its layout misses a field";
    outcome = errors keyboard.settings { options = [ "ctrl:nocaps" ]; };
    expectation = [ "field_absence" ];
  }
  {
    name = "a repetition states its delay and its rate";
    outcome = errors keyboard.settings {
      layout = "us";
      repetition = {
        delay = 300;
        rate = 50;
      };
    };
    expectation = [ ];
  }
  {
    name = "a repetition without its rate misses a field";
    outcome = errors keyboard.settings {
      layout = "us";
      repetition.delay = 300;
    };
    expectation = [ "field_absence" ];
  }
  {
    name = "the delay of a repetition is a number, never a text";
    outcome = errors keyboard.settings {
      layout = "us";
      repetition = {
        delay = "short";
        rate = 50;
      };
    };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the interface of a keyboard states every value";
    outcome = errors keyboard.interface {
      model = "pc105";
      layout = "de";
      variant = "nodeadkeys";
      options = [ ];
      repetition = null;
      bindings.style = null;
      session_variables = [
        {
          name = "XKB_CONFIG_ROOT";
          value = "/usr/share/X11/xkb";
          separator = null;
        }
      ];
    };
    expectation = [ ];
  }
  {
    name = "the interface of a keyboard names no directory of a registry of its own";
    outcome = errors keyboard.interface {
      model = null;
      layout = "de";
      variant = null;
      options = [ ];
      repetition = null;
      bindings.style = null;
      registry.directory = "/usr/share/X11/xkb";
    };
    expectation = [ "field_excess" ];
  }
]
