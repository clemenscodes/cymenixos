{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    contribution
    error
    packages
    permission
    ports
    process
    structure
    type
    ;
  inherit (builtins)
    any
    elemAt
    fromJSON
    length
    readFile
    split
    toJSON
    ;
  inherit (cymenixos.packages) kmod lib writeText;
  inherit (lib) hasInfix optional optionalAttrs;
  inherit (structure) field;
  restoration_states = type.enumeration [
    "omission"
    "activation"
  ];
  bridge_name = "docker0";
  base_configuration = fromJSON (readFile ./foreign_code/daemon.json);
  prefix = address: elemAt (split "/" address) 2;
  bridge_address = subnet: "${subnet.gateway}/${prefix subnet.address}";
  daemon_configuration =
    { restoration, subnets }:
    base_configuration
    // {
      "live-restore" = restoration == "activation";
    }
    // optionalAttrs (subnets != [ ]) {
      bip = bridge_address (elemAt subnets 0);
    };
  daemon_text = arguments: toJSON (daemon_configuration arguments);
  version_six_presence = subnet: hasInfix ":" subnet.address;
  subnet_error = error.mismatch.type {
    path = [
      "network"
      "subnets"
    ];
    expectation = "at most one subnet of version 4, the address of docker0";
    finding = "a subnet of version 6 or a second subnet, which docker0 cannot take";
  };
  subnet_conformity =
    subnets: length subnets <= 1 && !(any version_six_presence subnets);
  inherit (permission.resources) container_engine;
  group_realization = {
    resource_name = container_engine.name;
    actions = [ "administer" ];
    group = "docker";
  };
  daemon_path = "/etc/docker/daemon.json";
  daemon_file = text: {
    path = daemon_path;
    source = "${writeText "daemon.json" text}";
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
        daemon_path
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
      configuration,
    }:
    let
      pruning_presence = pruning != null;
      task = ports.flavors.virtualization.containers.pruning_task {
        program = "${docker}/bin/docker";
        inherit engine pruning;
      };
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
        (contribution ports.flavors.network.protection.firewall {
          bridges = [ bridge_name ];
        })
        (contribution ports.flavors.base.hierarchy {
          programs = [ docker ];
          groups = [ group_realization.group ];
          configuration_files = [ (daemon_file (daemon_text configuration)) ];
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
    ports.flavors.network.protection.firewall
    ports.flavors.session.account_services
    ports.flavors.base.hierarchy
  ];
  settings = structure "docker" {
    package = field type.derivation { default = packages.docker; };
    restoration = field restoration_states { default = "omission"; };
  };
  implementation =
    {
      node,
      settings,
      entries,
      ...
    }:
    let
      inherit (node.network) subnets;
      outcome = outcomes.${node.authority} {
        docker = settings.package;
        configuration = {
          inherit (settings) restoration;
          inherit subnets;
        };
        inherit (node) pruning;
        inherit (entries) engine;
      };
    in
    outcome
    // {
      errors = optional (!(subnet_conformity subnets)) subnet_error;
    };
}
