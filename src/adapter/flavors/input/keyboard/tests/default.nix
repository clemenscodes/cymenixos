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
    outcome = keyboard.presence.name;
    expectation = "option";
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
    name = "a keyboard states no variant, option or repetition by default";
    outcome = {
      inherit (filled_settings) variant options repetition;
    };
    expectation = {
      variant = null;
      options = [ ];
      repetition = null;
    };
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
      layout = "de";
      variant = "nodeadkeys";
      options = [ ];
      repetition = null;
    };
    expectation = [ ];
  }
]
