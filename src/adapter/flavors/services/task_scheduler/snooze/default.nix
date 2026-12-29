{ cymenixos, ... }:
let
  inherit (cymenixos.linux.structures) channels;
  inherit (cymenixos.linux) field_values invocation_program;
  inherit (cymenixos)
    adapter
    ports
    process
    type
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
    invocation_program.executable {
      name = "task-${task.name}";
      invocations = [
        (stamp_invocation task)
      ]
      ++ cymenixos.linux.absent_pools.presence_invocations {
        name = "task ${task.name}";
        inherit (task) invocation;
        paths = task.paths or [ ];
      };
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
        (work task)
      ];
    };
in
adapter {
  port = ports.flavors.services.task_scheduler;
  name = "snooze";
  kernel_interfaces = [ "linux" ];
  dependencies.realizations.tasks = type.realizations "tasks" channels.tasks;
  realizations = [
    "services"
    "root"
  ];
  required_realizations = [ "root" ];
  implementation =
    {
      node,
      dependencies,
      ...
    }:
    let
      receptions = cymenixos.linux.offer_values dependencies.realizations.tasks;
      received_tasks = field_values [ "tasks" ] receptions;
      tasks = node.tasks ++ received_tasks;
    in
    {
      interface.realization = {
        services = [
          {
            services = map service tasks;
            phases.start = map stamp_invocation tasks;
          }
        ];
        root = [
          {
            programs = [ snooze ];
            directories = [ { path = stamp_directory; } ];
          }
        ];
      };
    };
}
