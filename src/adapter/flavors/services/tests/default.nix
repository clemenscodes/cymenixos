{ cymenixos, ... }:
let
  inherit (builtins) attrNames head;
  inherit (cymenixos) filling process type;
  programs = import ../programs { inherit cymenixos; };
  message_bus = import ../message_bus { inherit cymenixos; };
  task_scheduler = import ../task_scheduler { inherit cymenixos; };
  task = {
    name = "trim";
    invocation = process.invocation "/usr/bin/fstrim" [ "--all" ];
  };
  task_time =
    value:
    let
      settings = filling {
        type = task_scheduler.settings;
        value.tasks = [ value ];
      };
    in
    (head settings.tasks).time;
  program_errors = type.errors {
    type = programs.settings;
    value = { };
  };
in
[
  {
    name = "every program service is an entry named by its service";
    outcome = programs.entry;
    expectation = "program";
  }
  {
    name = "a program without the invocation it hands off to misses a field";
    outcome = map (settings_error: settings_error.variant) program_errors;
    expectation = [ "field_absence" ];
  }
  {
    name = "the bus of the system receives the packages of its policies and the access of accounts";
    outcome = attrNames message_bus.reception.structure.fields;
    expectation = [
      "access"
      "providers"
    ];
  }
  {
    name = "a task without a time runs every hour at minute zero";
    outcome = task_time task;
    expectation = {
      hour = null;
      minute = 0;
      delay_bound.milliseconds = 0;
    };
  }
  {
    name = "a task at an hour keeps the minute and the delay it leaves out";
    outcome = task_time (task // { time.hour = 3; });
    expectation = {
      hour = 3;
      minute = 0;
      delay_bound.milliseconds = 0;
    };
  }
]
