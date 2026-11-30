{ core, platform }:
let
  inherit (builtins)
    attrNames
    baseNameOf
    concatStringsSep
    elemAt
    map
    match
    ;
  adapter = platform.tree.nodes."flavors/startup/init".adapters.runit;
  service = {
    name = "nix_daemon";
    invocation = core.process.invocation "/bin/daemon" [ ];
    log = null;
  };
  logging_service = service // {
    log.name = "nix_daemon";
  };
  logging = {
    recorder = core.process.invocation "/usr/bin/recorder" [ "-tt" ];
    directory = "/var/log";
  };
  outcome =
    logging_choice: services:
    adapter.implementation {
      contributions = [
        {
          inherit services;
          start_steps = [ ];
        }
      ];
      dependencies.logging = logging_choice;
    };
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
  other_service = service // {
    invocation = core.process.invocation "/bin/other_daemon" [ ];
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
    outcome = step_names [ service ] == step_names [ other_service ];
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
]
