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
  {
    name = "a duration in seconds is exact decimal text, never a float";
    outcome =
      map (milliseconds: process.seconds_text { inherit milliseconds; }) [
        100
        1000
        1050
        3600000
      ]
      ++ [ (process.minutes_text { milliseconds = 90000; }) ];
    expectation = [
      "0.1"
      "1"
      "1.05"
      "3600"
      "1.5"
    ];
  }
]
