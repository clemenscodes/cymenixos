{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (packages) kmod lib;
  inherit (lib) optional;
  inherit (core.module_system)
    adapter
    contribution
    structure
    type
    ;
  inherit (structure) field;
  inherit (core) permission process;
  inherit (permission.resources) container_engine;
  group_realization = {
    resource_name = container_engine.name;
    actions = [ "administer" ];
    group = "docker";
    messages = [ ];
  };
  daemon_file = {
    path = "/etc/docker/daemon.json";
    source = "${./foreign_code/daemon.json}";
  };
  pruning_task =
    {
      docker,
      engine,
      pruning,
    }:
    {
      name = "container_pruning_${engine}";
      invocation = process.invocation "${docker}/bin/docker" [
        "system"
        "prune"
        "--force"
      ];
      time = { inherit (pruning) hour minute; };
    };
  state_directory = {
    path = "/var/lib/docker";
    mode = "0710";
  };
  machine_service = docker: {
    name = "docker";
    log.name = "docker";
    invocation =
      process.invocation "${docker}/bin/dockerd" [
        "--config-file"
        daemon_file.path
      ]
      // {
        environment.PATH = "${kmod}/bin";
      };
  };
  account_service = docker: {
    name = "docker";
    invocation = process.invocation "${docker}/bin/dockerd-rootless" [ ] // {
      environment.PATH = "/usr/bin";
    };
  };
  machine_outcome =
    {
      docker,
      engine,
      pruning,
    }:
    let
      pruning_presence = pruning != null;
      task = pruning_task { inherit docker engine pruning; };
      task_contribution = contribution ports.flavors.services.task_scheduler {
        tasks = [ task ];
      };
      task_contributions = optional pruning_presence task_contribution;
    in
    {
      contributions = task_contributions ++ [
        (contribution ports.flavors.security.authorization {
          realizations = [ group_realization ];
        })
        (contribution ports.flavors.startup.init {
          services = [ (machine_service docker) ];
        })
        (contribution ports.flavors.base.hierarchy {
          programs = [ docker ];
          groups = [ group_realization.group ];
          configuration_files = [ daemon_file ];
          directories = [ state_directory ];
        })
      ];
    };
  account_outcome =
    { docker, ... }:
    {
      contributions = [
        (contribution ports.flavors.session.account_services {
          services.login = [ (account_service docker) ];
        })
        (contribution ports.flavors.base.hierarchy {
          programs = [ docker ];
        })
      ];
    };
  outcomes = {
    machine = machine_outcome;
    account = account_outcome;
  };
in
adapter {
  port = ports.flavors.virtualization.containers;
  name = "docker";
  receivers = [
    ports.flavors.services.task_scheduler
    ports.flavors.security.authorization
    ports.flavors.startup.init
    ports.flavors.session.account_services
    ports.flavors.base.hierarchy
  ];
  settings = structure "docker" {
    package = field type.derivation { default = packages.docker; };
  };
  implementation =
    {
      node,
      settings,
      entries,
      ...
    }:
    outcomes.${node.authority} {
      docker = settings.package;
      inherit (node) pruning;
      inherit (entries) engine;
    };
}
