{ core }:
let
  inherit (core.input) structures;
  inherit (core.module_system) filling type;
  error_variant = stated_error: stated_error.variant;
  exception_errors =
    value:
    map error_variant (
      type.errors {
        type = structures.exception;
        inherit value;
      }
    );
  empty_exception = filling {
    type = structures.exception;
    value = { };
  };
in
[
  {
    name = "an exception of the input leaves every field out by default";
    outcome = {
      inherit (empty_exception.keyboard) presence layout options;
      inherit (empty_exception.pointer) acceleration;
    };
    expectation = {
      presence = null;
      layout = null;
      options = null;
      acceleration = null;
    };
  }
  {
    name = "an exception states the layout of the keyboard of one program alone";
    outcome = exception_errors { keyboard.layout = "us"; };
    expectation = [ ];
  }
  {
    name = "an exception states the style of the key bindings of one program alone";
    outcome = exception_errors { keyboard.bindings.style = "vim_style"; };
    expectation = [ ];
  }
  {
    name = "an exception names no style of key bindings the keyboard does not know";
    outcome = exception_errors { keyboard.bindings.style = "emacs"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the bindings of a keyboard state no style by default";
    outcome = filling {
      type = structures.bindings;
      value = { };
    };
    expectation.style = null;
  }
  {
    name = "an exception declines the pointer by its absence";
    outcome = exception_errors { pointer.presence = "absence"; };
    expectation = [ ];
  }
  {
    name = "an exception names no acceleration the pointer does not know";
    outcome = exception_errors { pointer.acceleration = "fast"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "an exception names no third concern of the input";
    outcome = exception_errors { touch.gestures = "presence"; };
    expectation = [ "field_excess" ];
  }
]
