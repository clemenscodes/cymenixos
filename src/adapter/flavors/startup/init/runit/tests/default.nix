{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    baseNameOf
    concatStringsSep
    elemAt
    filter
    fromJSON
    head
    map
    match
    split
    toJSON
    ;
  inherit (cymenixos) process;
  adapter = cymenixos.tree.nodes."flavors/startup/init".adapters.runit;
  farm_document = entry: {
    inherit (entry) name;
    path = entry.path.text or entry.path;
  };
  farm_text = _: entries: "farm:${toJSON (map farm_document entries)}";
  script_program =
    attributes:
    let
      program = cymenixos.packages.writeShellApplication attributes;
    in
    {
      inherit (program) name text;
      outPath = "script:${program.text}";
    };
  text_packages = cymenixos.packages // {
    linkFarm = farm_text;
    writeShellApplication = script_program;
  };
  text_adapter = import ../. {
    cymenixos = cymenixos // {
      packages = text_packages;
    };
  };
  service = {
    name = "nix_daemon";
    invocation = process.invocation "/bin/daemon" [ ];
    log = null;
    dependencies = [ ];
    readiness = {
      variant = "execution";
      probe = null;
    };
  };
  logging_service = service // {
    log.name = "nix_daemon";
  };
  logging = {
    recorder = process.invocation "/usr/bin/recorder" [ "-tt" ];
    directory = "/var/log";
  };
  work = services: {
    inherit services;
    start_steps = [ ];
  };
  outcome =
    logging_choice: services:
    adapter.implementation {
      contributions = [ (work services) ];
      contribution_records = [
        {
          key = "flavors.(flavor).services.programs.(program)";
          value = work services;
        }
      ];
      dependencies.logging = logging_choice;
    };
  bus_port = cymenixos.tree.nodes."flavors/services/message_bus".port;
  bus_key = bus_port.key;
  bus_service = service // {
    name = "dbus";
    readiness = {
      variant = "probe";
      probe = process.invocation "/bin/test" [
        "-S"
        "/run/dbus/system_bus_socket"
      ];
    };
  };
  dependent_service = service // {
    name = "rtkit";
    dependencies = [ bus_port ];
  };
  dependent_bus_service = bus_service // {
    dependencies = [ bus_port ];
  };
  bus_outcome = adapter_outcome adapter;
  adapter_outcome =
    stated_adapter: bus_services:
    stated_adapter.implementation {
      contributions = [ (work ([ dependent_service ] ++ bus_services)) ];
      contribution_records = [
        {
          key = "flavors.(flavor).security.realtime_priority";
          value = work [ dependent_service ];
        }
        {
          key = bus_key;
          value = work bus_services;
        }
      ];
      dependencies.logging = logging;
    };
  bus_farm =
    let
      text_outcome = adapter_outcome text_adapter [ bus_service ];
      bus_hierarchy = (elemAt text_outcome.contributions 0).value;
      successor = elemAt bus_hierarchy.steps.completion 0;
    in
    (elemAt successor.invocation.arguments 3).text;
  farm_entries = text: fromJSON (head (match "farm:(.*)" text));
  farm_path =
    text: name:
    let
      name_presence = entry: entry.name == name;
    in
    (head (filter name_presence (farm_entries text))).path;
  service_file = service: file: farm_path (farm_path bus_farm service) file;
  plan_document =
    service: file: fromJSON (elemAt (split "\n" (service_file service file)) 2);
  readiness_errors =
    readiness:
    let
      unready_service = service // {
        inherit readiness;
      };
    in
    map cymenixos.error.description (outcome logging [ unready_service ]).errors;
  hierarchy =
    services:
    let
      inherit (outcome logging services) contributions;
    in
    (elemAt contributions 0).value;
  identity_pattern = "(.*)\\.[0-9a-f]{12}(.*)";
  identity_mark =
    text:
    let
      parts = match identity_pattern text;
      marked_text = "${elemAt parts 0}.identity${elemAt parts 1}";
    in
    if parts == null then text else marked_text;
  argument_text = argument: identity_mark argument.text;
  describe_step = step: {
    inherit (step) predecessors;
    name = identity_mark step.name;
    program = baseNameOf step.invocation.program;
    arguments = map argument_text step.invocation.arguments;
  };
  step_names =
    services:
    let
      inherit (hierarchy services) steps;
    in
    map (step: step.name) steps.transition;
  second_service = service // {
    invocation = process.invocation "/bin/other_daemon" [ ];
  };
  error_variants = result: map (entry: entry.variant) result.errors;
  farm_pattern = "/nix/store/[a-z0-9]+-(runit-services)";
  farm_name =
    text:
    let
      farm_match = match farm_pattern text;
    in
    if farm_match == null then text else elemAt farm_match 0;
  successor_record =
    contributed:
    let
      record = describe_step (elemAt contributed.steps.completion 0);
    in
    record // { arguments = map farm_name record.arguments; };
in
[
  {
    name = "runit hands the program runit on as the interface";
    outcome =
      match "/nix/store/[a-z0-9]+-runit-[0-9.]+/bin/runit"
        (outcome logging [ ]).interface.program;
    expectation = [ ];
  }
  {
    name = "runit contributes to the hierarchy alone";
    outcome =
      map (contribution: concatStringsSep "." contribution.receiver.path)
        (outcome logging [ ]).contributions;
    expectation = [ "flavors.base.hierarchy" ];
  }
  {
    name = "runit declares no dependency beside those of the init";
    outcome = attrNames adapter.dependencies;
    expectation = attrNames adapter.port.dependencies;
  }
  {
    name = "runit brings the commands that halt, power off and reboot";
    outcome = map (program: program.name) (hierarchy [ ]).programs;
    expectation = [ "runit-power-commands" ];
  }
  {
    name = "runit places its stages at the etc of the flavor";
    outcome = map (file: file.path) (hierarchy [ ]).configuration_files;
    expectation = [ "/etc/runit" ];
  }
  {
    name = "runit manages no link of a service";
    outcome = (hierarchy [ service ]).links or [ ];
    expectation = [ ];
  }
  {
    name = "runit links the services of the generation once it is complete";
    outcome = successor_record (hierarchy [ service ]);
    expectation = {
      name = "service_successor";
      program = "ln";
      arguments = [
        "--symbolic"
        "--force"
        "--no-target-directory"
        "runit-services"
        "/run/runit/service.successor"
      ];
      predecessors = [ "runtime" ];
    };
  }
  {
    name = "runit publishes the services of the generation in one rename";
    outcome = describe_step (elemAt (hierarchy [ ]).steps.completion 1);
    expectation = {
      name = "service_publication";
      program = "mv";
      arguments = [
        "--force"
        "--no-target-directory"
        "/run/runit/service.successor"
        "/run/runit/service"
      ];
      predecessors = [ "service_successor" ];
    };
  }
  {
    name = "runit prepares the supervision of every service";
    outcome = map describe_step (hierarchy [ service ]).steps.transition;
    expectation = [
      {
        name = "supervision nix_daemon.identity";
        program = "mkdir";
        arguments = [
          "--parents"
          "/run/runit/supervise.nix_daemon.identity"
        ];
        predecessors = [ "runtime" ];
      }
    ];
  }
  {
    name = "a service keeps its supervision while its plans stay the same";
    outcome = step_names [ service ] == step_names [ service ];
    expectation = true;
  }
  {
    name = "a service whose plan changes gets a supervision of its own";
    outcome = step_names [ service ] == step_names [ second_service ];
    expectation = false;
  }
  {
    name = "a service whose log changes gets a supervision of its own";
    outcome = step_names [ service ] == step_names [ logging_service ];
    expectation = false;
  }
  {
    name = "a service that states no log keeps no directory of a log";
    outcome = (hierarchy [ service ]).directories;
    expectation = [ ];
  }
  {
    name = "runit keeps the log of a service below the directory of the logs";
    outcome = (hierarchy [ logging_service ]).directories;
    expectation = [ { path = "/var/log/nix_daemon"; } ];
  }
  {
    name = "runit prepares the supervision of the log of a service as well";
    outcome =
      let
        inherit (hierarchy [ logging_service ]) steps;
      in
      map describe_step steps.transition;
    expectation = [
      {
        name = "supervision nix_daemon.identity";
        program = "mkdir";
        arguments = [
          "--parents"
          "/run/runit/supervise.nix_daemon.identity"
        ];
        predecessors = [ "runtime" ];
      }
      {
        name = "supervision nix_daemon.identity.log";
        program = "mkdir";
        arguments = [
          "--parents"
          "/run/runit/supervise.nix_daemon.identity.log"
        ];
        predecessors = [ "runtime" ];
      }
    ];
  }
  {
    name = "a flavor without a logging runs a service that states no log";
    outcome = error_variants (outcome null [ service ]);
    expectation = [ ];
  }
  {
    name = "a service that states a log in a flavor without a logging errs";
    outcome = error_variants (outcome null [ logging_service ]);
    expectation = [ "dependency_absence" ];
  }
  {
    name = "a service waits until every service of the port it depends on is ready";
    outcome =
      let
        document = plan_document "rtkit" "run";
        step = elemAt document.steps 0;
      in
      {
        inherit (step) name retry;
        program = baseNameOf step.invocation.program;
        arguments = map argument_text step.invocation.arguments;
        waits_for_supervision =
          let
            script = head (match "script:(.*)/bin/readiness" step.invocation.program);
            presence = text: cymenixos.packages.lib.hasInfix text script;
          in
          presence "-p \"$service_directory/supervise/ok\"" && presence "sv -w 1 check";
      };
    expectation = {
      name = "readiness dbus";
      retry = {
        interval.milliseconds = 100;
        time_bound.milliseconds = 15000;
      };
      program = "readiness";
      arguments = [ "/run/runit/service/dbus" ];
      waits_for_supervision = true;
    };
  }
  {
    name = "a service that exits with an error restarts after five seconds";
    outcome =
      let
        finish_text = head (
          match "script:(.*)/bin/finish" (service_file "dbus" "finish")
        );
        delay_pattern =
          ".*\nexit_status=\"\\$1\"\n"
          + "if \\[ \"\\$exit_status\" -gt 0 ]; then\n  sleep 5\nfi\n+";
      in
      match delay_pattern finish_text;
    expectation = [ ];
  }
  {
    name = "a service whose readiness is a probe checks with its probe";
    outcome = (plan_document "dbus" "check").handoff.program;
    expectation = "/bin/test";
  }
  {
    name = "a service that depends on a port without services is an error";
    outcome = map cymenixos.error.description (bus_outcome [ ]).errors;
    expectation = [
      (
        "services.rtkit: depends on services of port "
        + "flavors.(flavor).services.message_bus, none stated"
      )
    ];
  }
  {
    name = "runit cannot realize the readiness of a notification";
    outcome = readiness_errors {
      variant = "notification";
      probe = null;
    };
    expectation = [
      (
        "services.nix_daemon.readiness: expected a readiness runit realizes, "
        + "execution or probe, found notification"
      )
    ];
  }
  {
    name = "runit realizes the readiness of a probe";
    outcome = readiness_errors bus_service.readiness;
    expectation = [ ];
  }
  {
    name = "a service that depends on the port of its own services is a cycle";
    outcome =
      map cymenixos.error.description
        (bus_outcome [ dependent_bus_service ]).errors;
    expectation = [
      "services.dbus: cycle of dependencies"
    ];
  }
  {
    name = "services that wait for each other are a cycle";
    outcome =
      let
        realtime_port = cymenixos.tree.nodes."flavors/security/realtime_priority".port;
        waiting_bus_service = bus_service // {
          dependencies = [ realtime_port ];
        };
      in
      map cymenixos.error.description (bus_outcome [ waiting_bus_service ]).errors;
    expectation = [
      "services.rtkit -> services.dbus: cycle of dependencies"
    ];
  }
]
