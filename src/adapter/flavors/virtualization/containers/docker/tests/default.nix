{
  core,
  platform,
}:
let
  inherit (builtins)
    filter
    head
    match
    ;
  inherit (core.module_system) filling type;
  node = platform.tree.nodes."flavors/virtualization/containers";
  inherit (node.adapters) docker;
  outcome =
    {
      engine ? { },
      settings ? { },
    }:
    docker.implementation {
      node = filling {
        type = node.port.settings;
        value = engine;
      };
      settings = filling {
        type = docker.settings;
        value = settings;
      };
      dependencies = { };
      contributions = [ ];
      collection = { };
      entries = {
        flavor = "desktop";
        engine = "docker";
      };
      manifest = { };
      context = { };
    };
  machine_engine.authority = "machine";
  machine_arguments.engine = machine_engine;
  pruning_machine = machine_arguments // {
    engine = machine_engine // {
      pruning = { };
    };
  };
  receiver_key = contribution: contribution.receiver.key;
  receiver_keys = arguments: map receiver_key (outcome arguments).contributions;
  port_key = key: "flavors.(flavor).${key}";
  received_value =
    arguments: key:
    let
      receiver_match = contribution: contribution.receiver.key == port_key key;
      received = filter receiver_match (outcome arguments).contributions;
    in
    (head received).value;
  store_name = path: head (match "/nix/store/[a-z0-9]+-([^/]*).*" "${path}");
  package_name =
    path:
    let
      name = store_name path;
      versioned = match "(.*)-[0-9][^-]*" name;
    in
    if versioned == null then name else head versioned;
  package_file = path: head (match "/nix/store/[a-z0-9]+-[^/]*(.*)" "${path}");
  argument_text = argument: argument.text;
  service_record = service: {
    inherit (service) name;
    package = package_name service.invocation.program;
    file = package_file service.invocation.program;
    arguments = map argument_text service.invocation.arguments;
  };
  machine_service = head (received_value machine_arguments "startup.init")
    .services;
  account_service =
    head
      (received_value { } "session.account_services").services.login;
  machine_hierarchy = received_value machine_arguments "base.hierarchy";
  account_hierarchy = received_value { } "base.hierarchy";
  authorization_key = "security.authorization";
  machine_authorization = received_value machine_arguments authorization_key;
  setting_variants =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = docker.settings;
        inherit value;
      }
    );
in
[
  {
    name = "docker with the authority of the account runs in every account";
    outcome = receiver_keys { };
    expectation = [
      "flavors.(flavor).session.account_services"
      "flavors.(flavor).base.hierarchy"
    ];
  }
  {
    name = "the docker of an account is its rootless daemon at its first login";
    outcome = service_record account_service // {
      inherit (account_service.invocation) environment;
    };
    expectation = {
      name = "docker";
      package = "docker";
      file = "/bin/dockerd-rootless";
      arguments = [ ];
      environment.PATH = "/usr/bin";
    };
  }
  {
    name = "docker of the accounts states no error and no group";
    outcome = {
      errors = (outcome { }).errors or [ ];
      programs = map package_name account_hierarchy.programs;
      groups = account_hierarchy.groups or [ ];
    };
    expectation = {
      errors = [ ];
      programs = [ "docker" ];
      groups = [ ];
    };
  }
  {
    name = "docker of the machine keeps no acknowledgement beside the grants";
    outcome = (outcome machine_arguments).errors or [ ];
    expectation = [ ];
  }
  {
    name = "docker of the machine runs its daemon as a service of the init";
    outcome = receiver_keys machine_arguments;
    expectation = [
      "flavors.(flavor).security.authorization"
      "flavors.(flavor).startup.init"
      "flavors.(flavor).base.hierarchy"
    ];
  }
  {
    name = "the daemon of the machine reads its file and finds modprobe";
    outcome = service_record machine_service // {
      path = package_file machine_service.invocation.environment.PATH;
    };
    expectation = {
      name = "docker";
      package = "docker";
      file = "/bin/dockerd";
      arguments = [
        "--config-file"
        "/etc/docker/daemon.json"
      ];
      path = "/bin";
    };
  }
  {
    name = "the group docker reaches the socket of the daemon of the machine";
    outcome = {
      inherit (machine_hierarchy) groups directories;
      files = map (file: file.path) machine_hierarchy.configuration_files;
    };
    expectation = {
      groups = [ "docker" ];
      directories = [
        {
          path = "/var/lib/docker";
          mode = "0710";
        }
      ];
      files = [ "/etc/docker/daemon.json" ];
    };
  }
  {
    name = "an engine of the machine that prunes hands a task to the scheduler";
    outcome =
      let
        scheduler = received_value pruning_machine "services.task_scheduler";
        task = head scheduler.tasks;
      in
      {
        inherit (task) name time;
        package = package_name task.invocation.program;
        file = package_file task.invocation.program;
        arguments = map argument_text task.invocation.arguments;
      };
    expectation = {
      name = "container_pruning_docker";
      package = "docker";
      file = "/bin/docker";
      arguments = [
        "system"
        "prune"
        "--force"
      ];
      time = {
        hour = 3;
        minute = 0;
      };
    };
  }
  {
    name = "an engine of the machine that prunes nothing hands no task";
    outcome = map (key: key == "flavors.(flavor).services.task_scheduler") (
      receiver_keys machine_arguments
    );
    expectation = [
      false
      false
      false
    ];
  }
  {
    name = "docker leaves the pruning of an engine of the accounts to its port";
    outcome = (outcome { engine.pruning = { }; }).errors or [ ];
    expectation = [ ];
  }
  {
    name = "the grants of administer reach the socket through the group docker";
    outcome = machine_authorization.realizations;
    expectation = [
      {
        resource_name = "container_engine";
        actions = [ "administer" ];
        group = "docker";
        messages = [ ];
      }
    ];
  }
  {
    name = "an acknowledgement in the settings of docker is refused";
    outcome = setting_variants {
      acknowledgements.container_engine.administer = "machine_authority";
    };
    expectation = [ "field_excess" ];
  }
  {
    name = "a setting that docker does not declare is refused";
    outcome = setting_variants { storage_driver = "overlay2"; };
    expectation = [ "field_excess" ];
  }
]
