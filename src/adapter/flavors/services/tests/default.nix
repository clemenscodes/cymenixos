{ cymenixos, ... }:
let
  inherit (builtins) attrNames head;
  inherit (cymenixos) filling process type;
  programs = import ../programs { inherit cymenixos; };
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
    name = "the bus receives the packages of its policies, the access and the session services";
    outcome = attrNames cymenixos.linux.structures.channels.bus.fields;
    expectation = [
      "access"
      "providers"
      "session"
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
    name = "a task at an hour retains the minute and the delay it leaves out";
    outcome = task_time (task // { time.hour = 3; });
    expectation = {
      hour = 3;
      minute = 0;
      delay_bound.milliseconds = 0;
    };
  }
]
