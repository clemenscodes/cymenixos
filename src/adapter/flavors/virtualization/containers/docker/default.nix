{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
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
  inherit (lib)
    hasInfix
    optional
    optionalAttrs
    optionals
    ;
  inherit (structure) field;
  age_arguments =
    age:
    optionals (age != null) [
      "--filter"
      "until=${toString (age.milliseconds / 1000)}s"
    ];
  pruning_task =
    {
      program,
      engine,
      pruning,
    }:
    {
      name = "container_pruning_${engine}";
      invocation = process.invocation program (
        [
          "system"
          "prune"
          "--force"
        ]
        ++ optional (pruning.images == "all") "--all"
        ++ optional pruning.volume_removal "--volumes"
        ++ age_arguments pruning.age
      );
      time = { inherit (pruning) hour minute; };
    };
  age_error = error.mismatch.type {
    path = [
      "pruning"
      "age"
    ];
    expectation = "no age where the pruning removes volumes";
    finding = "an age, which docker system prune applies to no volume";
  };
  age_errors =
    pruning:
    let
      age_presence = pruning != null && pruning.age != null;
      volume_removal = pruning != null && pruning.volume_removal;
    in
    optional (age_presence && volume_removal) age_error;
  bridge_name = "docker0";
  base_configuration = fromJSON (readFile ./foreign_code/daemon.json);
  prefix = address: elemAt (split "/" address) 2;
  bridge_address = subnet: "${subnet.gateway}/${prefix subnet.address}";
  daemon_configuration =
    { restoration, subnets }:
    base_configuration
    // {
      "live-restore" = restoration;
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
      task = pruning_task {
        program = "${docker}/bin/docker";
        inherit engine pruning;
      };
      task_realization = {
        tasks = [ task ];
      };
      task_realizations = optional pruning_presence task_realization;
    in
    {
      interface.realization = {
        tasks = task_realizations;
        authorization = [
          {
            realizations = [ group_realization ];
          }
        ];
        services = [
          {
            services = [ (machine_service docker) ];
          }
        ];
        firewall = [
          {
            bridges = [ bridge_name ];
          }
        ];
        root = [
          {
            programs = [ docker ];
            groups = [ group_realization.group ];
            configuration_files = [ (daemon_file (daemon_text configuration)) ];
            directories = [ state_directory ];
          }
        ];
      };
    };
  account_outcome =
    { docker, ... }:
    {
      interface.realization = {
        account_services = [
          {
            services.login = [ (account_service docker) ];
          }
        ];
        root = [
          {
            programs = [ docker ];
          }
        ];
      };
    };
  outcomes = {
    machine = machine_outcome;
    account = account_outcome;
  };
in
adapter {
  port = ports.flavors.virtualization.containers;
  name = "docker";
  kernel_interfaces = [ "linux" ];
  realizations = [
    "tasks"
    "authorization"
    "services"
    "firewall"
    "account_services"
    "root"
  ];
  required_realizations = [
    "authorization"
    "root"
  ];
  settings = structure "docker" {
    package = field type.derivation { default = packages.docker; };
    restoration = field type.boolean { default = false; };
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
      errors =
        optional (!(subnet_conformity subnets)) subnet_error ++ age_errors node.pruning;
    };
}
