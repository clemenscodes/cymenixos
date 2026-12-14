{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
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
  invocation_program.executable =
    arguments: "/program/${arguments.name}/${toJSON arguments}";
  snooze = import ../. {
    cymenixos = cymenixos // {
      inherit packages;
      linux = cymenixos.linux // {
        inherit invocation_program;
      };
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
      dependencies.realizations.tasks = [
        {
          path = [ "provider" ];
          entry_names = { };
          value.tasks = received_tasks;
        }
      ];
    };
  realization = tasks: (implementation tasks [ ]).interface.realization;
  received_init =
    tasks: received_tasks:
    head (implementation tasks received_tasks).interface.realization.services;
  init = tasks: head (realization tasks).services;
  root_work = tasks: head (realization tasks).root;
  argument_text = argument: argument.text;
  service_arguments = service: map argument_text service.invocation.arguments;
  hourly = head (init [ task ]).services;
  daily = head (init [ daily_task ]).services;
  work_program =
    service:
    let
      work = elemAt (service_arguments service) 11;
    in
    fromJSON (head (match "/program/task-[a-z]+/(.*)" work));
  stamp_invocation =
    stamp: process.invocation "/coreutils/bin/touch" [ "/run/snooze/${stamp}" ];
  stamp_record = stamp: fromJSON (toJSON (stamp_invocation stamp));
in
[
  {
    name = "snooze offers its realization in the channels services and root";
    outcome = attrNames (realization [ task ]);
    expectation = [
      "root"
      "services"
    ];
  }
  {
    name = "a task another port offers runs after the tasks of the node";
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
      "/program/task-trim/${
        toJSON {
          name = "task-trim";
          invocations = [ (stamp_invocation "trim") ];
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
      inherit (work_program hourly) invocations handoff;
    };
    expectation = {
      invocations = [ (stamp_record "trim") ];
      handoff = fromJSON (toJSON invocation);
    };
  }
  {
    name = "snooze stamps every task at the start of its flavor";
    outcome =
      (init [
        task
        daily_task
      ]).phases.start;
    expectation = [
      (stamp_invocation "trim")
      (stamp_invocation "report")
    ];
  }
  {
    name = "snooze installs itself and a directory for its stamps";
    outcome = root_work [ task ];
    expectation = {
      programs = [ "/snooze" ];
      directories = [ { path = "/run/snooze"; } ];
    };
  }
  {
    name = "no task leaves snooze without services and invocations";
    outcome = [
      (length (init [ ]).services)
      (length (init [ ]).phases.start)
    ];
    expectation = [
      0
      0
    ];
  }
]
