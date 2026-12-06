{ cymenixos, ... }:
let
  inherit (builtins)
    concatMap
    concatStringsSep
    elem
    filter
    genericClosure
    hashString
    substring
    ;
  inherit (cymenixos)
    adapter
    contribution
    error
    plan_file
    ports
    process
    table
    ;
  inherit (cymenixos.packages)
    busybox
    coreutils
    execline
    lib
    linkFarm
    runit
    util-linux
    writeShellApplication
    ;
  inherit (lib) optional optionals;
  inherit (table) identity item_key;
  inherit (contribution) values;
  shutdown = import ./shutdown {
    inherit
      busybox
      coreutils
      process
      util-linux
      ;
  };
  shutdown_plan =
    contributed_steps:
    let
      contributed_names = map (step: step.name) contributed_steps;
      succeeding_step =
        step: step // { predecessors = step.predecessors ++ contributed_names; };
    in
    shutdown
    // {
      steps = contributed_steps ++ map succeeding_step shutdown.steps;
    };
  supervision_path = name: "/run/runit/supervise.${name}";
  directory_invocation =
    arguments: process.invocation "${coreutils}/bin/mkdir" arguments;
  service_path = "/run/runit/service";
  successor_path = "${service_path}.successor";
  runtime_succession = {
    predecessors = [ "runtime" ];
  };
  log_presence = service: service.log != null;
  log_directory = logging: service: "${logging.directory}/${service.log.name}";
  merged_invocation =
    invocation:
    let
      stream_arguments = map process.argument.text [
        "-c"
        "2"
        "1"
        invocation.program
      ];
    in
    invocation
    // {
      program = "${execline.bin}/bin/fdmove";
      arguments = stream_arguments ++ invocation.arguments;
    };
  recorder_invocation =
    logging: service:
    let
      inherit (logging) recorder;
      directory = log_directory logging service;
      directory_argument = process.argument.text directory;
    in
    recorder
    // {
      arguments = recorder.arguments ++ [ directory_argument ];
    };
  file_identity =
    files:
    let
      file_paths = concatStringsSep " " (map toString files);
    in
    substring 0 12 (hashString "sha256" file_paths);
  restart_delay.seconds = 5;
  finish_program = writeShellApplication {
    name = "finish";
    runtimeInputs = [ coreutils ];
    text = ''
      exit_status="$1"
      if [ "$exit_status" -gt 0 ]; then
        sleep ${toString restart_delay.seconds}
      fi
    '';
  };
  finish_file = "${finish_program}/bin/finish";
  farm_entry = name: path: { inherit name path; };
  readiness_retry = {
    interval.milliseconds = 100;
    time_bound.milliseconds = 15000;
  };
  readiness_program = writeShellApplication {
    name = "readiness";
    runtimeInputs = [ runit ];
    text = ''
      service_directory="$1"
      if [ ! -p "$service_directory/supervise/ok" ]; then
        exit 1
      fi
      sv -w 1 check "$service_directory" > /dev/null
    '';
  };
  readiness_step =
    dependency_service:
    let
      inherit (dependency_service) name;
      check_invocation = process.invocation "${readiness_program}/bin/readiness" [
        "${service_path}/${name}"
      ];
    in
    process.step "readiness ${name}" check_invocation {
      retry = readiness_retry;
    };
  probe_presence = service: service.readiness.variant == "probe";
  check_plan =
    service: plan_file.executable "check" { handoff = service.readiness.probe; };
  supervision =
    logging: dependency_services: service:
    let
      log_connection = logging != null && log_presence service;
      service_invocation =
        if log_connection then
          merged_invocation service.invocation
        else
          service.invocation;
      service_plan = plan_file.executable "run" {
        steps = map readiness_step (dependency_services service);
        handoff = service_invocation;
      };
      check_plans = optional (probe_presence service) (check_plan service);
      log_plan = plan_file.executable "run" {
        handoff = recorder_invocation logging service;
      };
      plans = [ service_plan ] ++ check_plans ++ optional log_connection log_plan;
      supervision_name = "${service.name}.${
        file_identity (plans ++ [ finish_file ])
      }";
      log_supervision_name = "${supervision_name}.log";
      log_entries = [
        (farm_entry "log/run" log_plan)
        (farm_entry "log/supervise" (supervision_path log_supervision_name))
      ];
      check_entries = map (farm_entry "check") check_plans;
      entries = [
        (farm_entry "run" service_plan)
        (farm_entry "finish" finish_file)
        (farm_entry "supervise" (supervision_path supervision_name))
      ]
      ++ check_entries
      ++ optionals log_connection log_entries;
      directory = linkFarm "service-${service.name}" entries;
      log_names = optional log_connection log_supervision_name;
    in
    {
      entry = farm_entry service.name directory;
      names = [ supervision_name ] ++ log_names;
    };
  supervision_step =
    supervision_name:
    process.step "supervision ${supervision_name}" (directory_invocation [
      "--parents"
      (supervision_path supervision_name)
    ]) runtime_succession;
  power_command = name: argument: {
    name = "bin/${name}";
    path = plan_file.executable name {
      handoff = process.invocation "${runit}/bin/runit-init" [ argument ];
    };
  };
  power_commands = linkFarm "runit-power-commands" [
    (power_command "halt" "0")
    (power_command "poweroff" "0")
    (power_command "reboot" "6")
  ];
  service_supervision = process.invocation "${runit}/bin/runsvdir" [
    "-P"
    service_path
  ];
  stage = name: plan: {
    inherit name;
    path = plan_file.executable name plan;
  };
  service_name = service: service.name;
  service_error_path = service: [
    "services"
    service.name
  ];
  readiness_errors =
    service:
    let
      notification_error = error.mismatch.type {
        path = service_error_path service ++ [ "readiness" ];
        expectation = "a readiness runit realizes, execution or probe";
        finding = "notification";
      };
    in
    optional (service.readiness.variant == "notification") notification_error;
  logging_error = error.absence.dependency {
    path = [ ];
    dependency_name = "logging";
    inherit (cymenixos.ports.flavors.base.logging) key;
  };
in
adapter {
  port = ports.flavors.startup.init;
  name = "runit";
  receivers = [ ports.flavors.base.hierarchy ];
  implementation =
    {
      contributions,
      contribution_records,
      dependencies,
      ...
    }:
    let
      inherit (dependencies) logging;
      record_value = record: record.value;
      port_services =
        port:
        let
          key_presence = record: record.key == port.key;
          port_records = filter key_presence contribution_records;
        in
        values [ "services" ] (map record_value port_records);
      dependency_services = service: concatMap port_services service.dependencies;
      dependency_errors =
        service:
        let
          absence = port: port_services port == [ ];
          service_error =
            port:
            error.absence.service {
              path = service_error_path service;
              inherit (port) key;
            };
        in
        map service_error (filter absence service.dependencies);
      name_item = name: { key = name; };
      dependency_items =
        service:
        let
          dependency_names = map service_name (dependency_services service);
        in
        map name_item dependency_names;
      service_table = table service_name identity services;
      successor_items = item: dependency_items service_table.${item.key};
      reached_names =
        service:
        map item_key (genericClosure {
          startSet = dependency_items service;
          operator = successor_items;
        });
      cycle_presence = service: elem service.name (reached_names service);
      cyclic_services = filter cycle_presence services;
      cycle_error = error.cycle {
        paths = map service_error_path cyclic_services;
      };
      cycle_errors = optional (cyclic_services != [ ]) cycle_error;
      logging_presence = logging != null;
      services = values [ "services" ] contributions;
      logging_services = filter log_presence services;
      logged_services = optionals logging_presence logging_services;
      stages = linkFarm "runit-stages" [
        (stage "1" { steps = values [ "start_steps" ] contributions; })
        (stage "2" {
          handoff = service_supervision // {
            environment.PATH = "${runit}/bin";
          };
        })
        (stage "3" (shutdown_plan (values [ "shutdown_steps" ] contributions)))
      ];
      supervisions = map (supervision logging dependency_services) services;
      supervision_names = concatMap (record: record.names) supervisions;
      supervision_steps = map supervision_step supervision_names;
      service_entries = map (record: record.entry) supervisions;
      service_farm = linkFarm "runit-services" service_entries;
      successor_invocation = process.invocation "${coreutils}/bin/ln" [
        "--symbolic"
        "--force"
        "--no-target-directory"
        "${service_farm}"
        successor_path
      ];
      publication_invocation = process.invocation "${coreutils}/bin/mv" [
        "--force"
        "--no-target-directory"
        successor_path
        service_path
      ];
      successor_step =
        process.step "service_successor" successor_invocation
          runtime_succession;
      successor_order.predecessors = [ "service_successor" ];
      publication_step =
        process.step "service_publication" publication_invocation
          successor_order;
      log_directory_entry = service: {
        path = log_directory logging service;
      };
      logging_absence = !logging_presence && logging_services != [ ];
    in
    {
      interface.program = "${runit}/bin/runit";
      contributions = [
        (contribution ports.flavors.base.hierarchy {
          programs = [ power_commands ];
          configuration_files = [
            {
              path = "/etc/runit";
              source = "${stages}";
            }
          ];
          directories = map log_directory_entry logged_services;
          steps = {
            transition = supervision_steps;
            completion = [
              successor_step
              publication_step
            ];
          };
        })
      ];
      errors =
        optional logging_absence logging_error
        ++ concatMap dependency_errors services
        ++ concatMap readiness_errors services
        ++ cycle_errors;
    };
}
