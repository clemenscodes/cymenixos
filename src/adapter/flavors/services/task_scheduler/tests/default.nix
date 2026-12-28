{ cymenixos, ... }:
let
  inherit (builtins) head;
  inherit (cymenixos) filling process type;
  task_scheduler = import ../. { inherit cymenixos; };
  marker_name = marker: marker.name;
  errors =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = task_scheduler.settings;
        inherit value;
      }
    );
  channel_errors =
    value:
    map (channel_error: channel_error.variant) (
      type.errors {
        type = cymenixos.linux.structures.channels.tasks;
        inherit value;
      }
    );
  invocation = process.invocation "/usr/bin/fstrim" [ "--all" ];
  task = {
    name = "trim";
    inherit invocation;
  };
  filled_time =
    time:
    (head
      (filling {
        type = task_scheduler.settings;
        value.tasks = [ (task // { inherit time; }) ];
      }).tasks
    ).time;
in
[
  {
    name = "the task scheduler of a flavor is an option";
    outcome = task_scheduler.adapters.name;
    expectation = "optional";
  }
  {
    name = "a change of the task scheduler needs an activation";
    outcome = task_scheduler.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the task scheduler belongs to the machine";
    outcome = map marker_name task_scheduler.markers;
    expectation = [ "authority.machine" ];
  }
  {
    name = "the scheduler receives tasks of the form of its settings";
    outcome = channel_errors { tasks = [ task ]; };
    expectation = [ ];
  }
  {
    name = "a received task without its invocation misses a field";
    outcome = channel_errors { tasks = [ { name = "trim"; } ]; };
    expectation = [ "field_absence" ];
  }
  {
    name = "a scheduler without tasks conforms";
    outcome = errors { };
    expectation = [ ];
  }
  {
    name = "a task with a name and an invocation conforms";
    outcome = errors { tasks = [ task ]; };
    expectation = [ ];
  }
  {
    name = "a task without a time runs every hour with no delay";
    outcome = filled_time { };
    expectation = {
      hour = null;
      minute = 0;
      delay_bound.milliseconds = 0;
    };
  }
  {
    name = "a task with a time retains its hour, its minute and its delay";
    outcome = filled_time {
      hour = 4;
      minute = 30;
      delay_bound.milliseconds = 60000;
    };
    expectation = {
      hour = 4;
      minute = 30;
      delay_bound.milliseconds = 60000;
    };
  }
  {
    name = "a task without its invocation misses a field";
    outcome = errors { tasks = [ { name = "trim"; } ]; };
    expectation = [ "field_absence" ];
  }
  {
    name = "a task without its name misses a field";
    outcome = errors { tasks = [ { inherit invocation; } ]; };
    expectation = [ "field_absence" ];
  }
  {
    name = "an hour of a task that is no integer is a mismatch";
    outcome = errors { tasks = [ (task // { time.hour = "noon"; }) ]; };
    expectation = [ "type_mismatch" ];
  }
]
