{ cymenixos, ... }:
let
  inherit (builtins)
    elemAt
    fromJSON
    head
    length
    match
    toJSON
    ;
  inherit (cymenixos) process;
  packages = {
    coreutils = "/coreutils";
    snooze = "/snooze";
  };
  plan_file.executable = name: plan: "/plan/${name}/${toJSON plan}";
  snooze = import ../. {
    cymenixos = cymenixos // {
      inherit packages plan_file;
    };
  };
  invocation = process.invocation "/usr/bin/fstrim" [ "--all" ];
  task = {
    name = "trim";
    inherit invocation;
    time = {
      hour = null;
      minute = 0;
      delay_bound.milliseconds = 0;
    };
  };
  daily_task = task // {
    name = "report";
    time = {
      hour = 3;
      minute = 15;
      delay_bound.milliseconds = 90000;
    };
  };
  implementation =
    tasks: received_tasks:
    snooze.implementation {
      node = { inherit tasks; };
      contributions = [ { tasks = received_tasks; } ];
    };
  contributions = tasks: (implementation tasks [ ]).contributions;
  received_init =
    tasks: received_tasks:
    (elemAt (implementation tasks received_tasks).contributions 0).value;
  receiver_key = contribution: contribution.receiver.key;
  init = tasks: (elemAt (contributions tasks) 0).value;
  hierarchy = tasks: (elemAt (contributions tasks) 1).value;
  argument_text = argument: argument.text;
  service_arguments = service: map argument_text service.invocation.arguments;
  hourly = head (init [ task ]).services;
  daily = head (init [ daily_task ]).services;
  work_plan =
    service:
    let
      work = elemAt (service_arguments service) 11;
    in
    fromJSON (head (match "/plan/task-[a-z]+/(.*)" work));
  step_name = step: step.name;
in
[
  {
    name = "snooze contributes to the init and to the hierarchy";
    outcome = map receiver_key (contributions [ task ]);
    expectation = [
      "flavors.(flavor).startup.init"
      "flavors.(flavor).base.hierarchy"
    ];
  }
  {
    name = "a task another port contributes runs after the tasks of the node";
    outcome =
      map (service: service.name)
        (received_init [ task ] [ daily_task ]).services;
    expectation = [
      "task-trim"
      "task-report"
    ];
  }
  {
    name = "a task runs as a service named after it";
    outcome =
      map (service: service.name)
        (init [
          task
          daily_task
        ]).services;
    expectation = [
      "task-trim"
      "task-report"
    ];
  }
  {
    name = "a task without an hour is waited for every hour at its minute";
    outcome = service_arguments hourly;
    expectation = [
      "-H"
      "*"
      "-M"
      "0"
      "-J"
      "0"
      "-s"
      "1h"
      "-t"
      "/run/snooze/trim"
      "--"
      "/plan/task-trim/${
        toJSON {
          steps = [
            (process.step "stamp" (process.invocation "/coreutils/bin/touch" [
              "/run/snooze/trim"
            ]) { })
          ];
          handoff = invocation;
        }
      }"
    ];
  }
  {
    name =
      "a task with an hour is waited for every day at its hour, minute"
      + " and delay";
    outcome = [
      (elemAt (service_arguments daily) 1)
      (elemAt (service_arguments daily) 3)
      (elemAt (service_arguments daily) 5)
      (elemAt (service_arguments daily) 7)
    ];
    expectation = [
      "3"
      "15"
      "90"
      "1d"
    ];
  }
  {
    name = "a service of snooze starts the program snooze";
    outcome = hourly.invocation.program;
    expectation = "/snooze/bin/snooze";
  }
  {
    name = "the work of a task stamps it and then hands off to its invocation";
    outcome = {
      steps = map step_name (work_plan hourly).steps;
      inherit (work_plan hourly) handoff;
    };
    expectation = {
      steps = [ "stamp" ];
      handoff = fromJSON (toJSON invocation);
    };
  }
  {
    name = "snooze stamps every task at the start of its flavor";
    outcome =
      map step_name
        (init [
          task
          daily_task
        ]).start_steps;
    expectation = [
      "task_stamp trim"
      "task_stamp report"
    ];
  }
  {
    name = "snooze installs itself and a directory for its stamps";
    outcome = hierarchy [ task ];
    expectation = {
      programs = [ "/snooze" ];
      directories = [ { path = "/run/snooze"; } ];
    };
  }
  {
    name = "no task leaves snooze without services and steps";
    outcome = [
      (length (init [ ]).services)
      (length (init [ ]).start_steps)
    ];
    expectation = [
      0
      0
    ];
  }
]
