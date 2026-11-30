{ core }:
let
  inherit (core) process storage;
  inherit (core.module_system) type;
  step_errors =
    retry:
    let
      invocation = process.invocation "/bin/mount" [ "/dev/vda" ];
      step = process.step "root" invocation { inherit retry; };
      errors = type.errors {
        type = process.structures.step;
        value = step;
      };
      error_variant = step_error: step_error.variant;
    in
    map error_variant errors;
in
[
  {
    name = "a retry states its interval and its time bound as durations";
    outcome = step_errors storage.device_retry;
    expectation = [ ];
  }
  {
    name = "a retry refuses an interval in milliseconds beside its time bound";
    outcome = step_errors {
      interval_milliseconds = 250;
      time_bound_milliseconds = 15000;
    };
    expectation = [
      "field_excess"
      "field_excess"
      "field_absence"
      "field_absence"
    ];
  }
  {
    name = "a step invokes its program with texts as its arguments";
    outcome =
      process.program_step "root" "/bin/mount"
        [ "/dev/vda" ]
        [
          "devices"
        ];
    expectation = {
      name = "root";
      invocation = {
        program = "/bin/mount";
        arguments = [ (process.argument.text "/dev/vda") ];
      };
      predecessors = [ "devices" ];
    };
  }
]
