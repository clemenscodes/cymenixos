{
  core,
  ports,
  packages,
  plan_file,
  ...
}:
let
  inherit (builtins)
    concatMap
    concatStringsSep
    filter
    hashString
    substring
    ;
  inherit (packages)
    coreutils
    execline
    lib
    linkFarm
    runit
    util-linux
    ;
  inherit (lib) optional optionals;
  inherit (core.module_system) adapter contribution error;
  inherit (core) process;
  inherit (contribution) values;
  shutdown = import ./shutdown { inherit coreutils process util-linux; };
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
  plan_identity =
    plans:
    let
      plan_paths = concatStringsSep " " (map toString plans);
    in
    substring 0 12 (hashString "sha256" plan_paths);
  farm_entry = name: path: { inherit name path; };
  supervision =
    logging: service:
    let
      log_connection = logging != null && log_presence service;
      service_invocation =
        if log_connection then
          merged_invocation service.invocation
        else
          service.invocation;
      service_plan = plan_file.executable "run" {
        handoff = service_invocation;
      };
      log_plan = plan_file.executable "run" {
        handoff = recorder_invocation logging service;
      };
      plans = [ service_plan ] ++ optional log_connection log_plan;
      supervision_name = "${service.name}.${plan_identity plans}";
      log_supervision_name = "${supervision_name}.log";
      log_entries = [
        (farm_entry "log/run" log_plan)
        (farm_entry "log/supervise" (supervision_path log_supervision_name))
      ];
      entries = [
        (farm_entry "run" service_plan)
        (farm_entry "supervise" (supervision_path supervision_name))
      ]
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
  logging_error = error.absence.dependency {
    path = [ ];
    dependency_name = "logging";
    inherit (ports.flavors.base.logging) key;
  };
in
adapter {
  port = ports.flavors.startup.init;
  name = "runit";
  receivers = [ ports.flavors.base.hierarchy ];
  implementation =
    { contributions, dependencies, ... }:
    let
      inherit (dependencies) logging;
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
        (stage "3" shutdown)
      ];
      supervisions = map (supervision logging) services;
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
      successor_step = process.step "service_successor" successor_invocation {
        predecessors = [ "runtime" ];
      };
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
      errors = optional logging_absence logging_error;
    };
}
