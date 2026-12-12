{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    contribution
    plan_file
    ports
    process
    ;
  inherit (cymenixos.packages) coreutils snooze;
  stamp_directory = "/run/snooze";
  stamp_path = task: "${stamp_directory}/${task.name}";
  stamp_invocation =
    task: process.invocation "${coreutils}/bin/touch" [ (stamp_path task) ];
  hour_pattern = time: if time.hour == null then "*" else toString time.hour;
  period = time: if time.hour == null then "1h" else "1d";
  work =
    task:
    plan_file.executable "task-${task.name}" {
      steps = [ (process.step "stamp" (stamp_invocation task) { }) ];
      handoff = task.invocation;
    };
  service =
    task:
    let
      inherit (task) time;
      name = "task-${task.name}";
    in
    {
      inherit name;
      log = { inherit name; };
      invocation = process.invocation "${snooze}/bin/snooze" [
        "-H"
        (hour_pattern time)
        "-M"
        (toString time.minute)
        "-J"
        (toString (time.delay_bound.milliseconds / 1000))
        "-s"
        (period time)
        "-t"
        (stamp_path task)
        "--"
        "${work task}"
      ];
    };
  stamp_step =
    task: process.step "task_stamp ${task.name}" (stamp_invocation task) { };
in
adapter {
  port = ports.flavors.services.task_scheduler;
  name = "snooze";
  receivers = [
    ports.flavors.startup.init
    ports.flavors.base.hierarchy
  ];
  implementation =
    {
      node,
      contributions,
      ...
    }:
    let
      received_tasks = contribution.values [ "tasks" ] contributions;
      tasks = node.tasks ++ received_tasks;
    in
    {
      contributions = [
        (contribution ports.flavors.startup.init {
          services = map service tasks;
          start_steps = map stamp_step tasks;
        })
        (contribution ports.flavors.base.hierarchy {
          programs = [ snooze ];
          directories = [ { path = stamp_directory; } ];
        })
      ];
    };
}
