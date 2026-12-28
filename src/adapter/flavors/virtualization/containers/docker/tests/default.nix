{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    filter
    head
    match
    ;
  inherit (cymenixos) filling type;
  node = cymenixos.tree.nodes."flavors/virtualization/containers";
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
  pruning_arguments =
    pruning:
    let
      stated_settings = {
        engine = pruning_machine.engine // {
          inherit pruning;
        };
      };
      scheduler = received_value stated_settings "tasks";
    in
    map argument_text (head scheduler.tasks).invocation.arguments;
  channel_names =
    arguments:
    let
      inherit ((outcome arguments).interface) realization;
      offer_presence = channel: realization.${channel} != [ ];
    in
    filter offer_presence (attrNames realization);
  received_value =
    arguments: channel: head (outcome arguments).interface.realization.${channel};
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
  machine_service = head (received_value machine_arguments "services").services;
  account_service = head (received_value { } "account_services").services.login;
  machine_root_work = received_value machine_arguments "root";
  account_root_work = received_value { } "root";
  authorization_key = "authorization";
  machine_authorization = received_value machine_arguments authorization_key;
  daemon_source =
    arguments: (head (received_value arguments "root").configuration_files).source;
  setting_variants =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = docker.settings;
        inherit value;
      }
    );
  subnet_errors =
    subnets:
    let
      result = outcome {
        engine = machine_engine // {
          network = { inherit subnets; };
        };
      };
    in
    map (entry: entry.variant) result.errors;
in
[
  {
    name = "docker with the authority of the account runs in every account";
    outcome = channel_names { };
    expectation = [
      "account_services"
      "root"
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
      programs = map package_name account_root_work.programs;
      groups = account_root_work.groups or [ ];
    };
    expectation = {
      errors = [ ];
      programs = [ "docker" ];
      groups = [ ];
    };
  }
  {
    name = "docker of the machine retains no acknowledgement beside the grants";
    outcome = (outcome machine_arguments).errors or [ ];
    expectation = [ ];
  }
  {
    name = "docker of the machine runs its daemon as a service of the init";
    outcome = channel_names machine_arguments;
    expectation = [
      "authorization"
      "firewall"
      "root"
      "services"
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
      inherit (machine_root_work) groups directories;
      files = map (file: file.path) machine_root_work.configuration_files;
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
        scheduler = received_value pruning_machine "tasks";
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
    outcome = map (key: key == "tasks") (channel_names machine_arguments);
    expectation = [
      false
      false
      false
      false
    ];
  }
  {
    name = "a pruning of docker of every image and the volumes adds their flags";
    outcome = pruning_arguments {
      images = "all";
      volume_removal = true;
    };
    expectation = [
      "system"
      "prune"
      "--force"
      "--all"
      "--volumes"
    ];
  }
  {
    name = "a pruning of docker with an age removes only what is older than its seconds";
    outcome = pruning_arguments { age.milliseconds = 5400000; };
    expectation = [
      "system"
      "prune"
      "--force"
      "--filter"
      "until=5400s"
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
  {
    name = "docker of the machine hands its bridge docker0 to the firewall";
    outcome = (received_value machine_arguments "firewall").bridges;
    expectation = [ "docker0" ];
  }
  {
    name = "docker restores no containers across a restart by default";
    outcome =
      (filling {
        type = docker.settings;
        value = { };
      }).restoration;
    expectation = false;
  }
  {
    name = "a restoration of the containers changes the file of the daemon";
    outcome =
      daemon_source machine_arguments == daemon_source (
        machine_arguments
        // {
          settings.restoration = true;
        }
      );
    expectation = false;
  }
  {
    name = "a subnet of the engine changes the file of the daemon";
    outcome =
      daemon_source machine_arguments == daemon_source {
        engine = machine_engine // {
          network.subnets = [
            {
              address = "172.18.0.0/16";
              gateway = "172.18.0.1";
            }
          ];
        };
      };
    expectation = false;
  }
  {
    name = "a second subnet of docker is refused, since docker0 takes one address";
    outcome = subnet_errors [
      {
        address = "172.18.0.0/16";
        gateway = "172.18.0.1";
      }
      {
        address = "172.19.0.0/16";
        gateway = "172.19.0.1";
      }
    ];
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a subnet of version 6 of docker is refused";
    outcome = subnet_errors [
      {
        address = "fd00:d0c::/64";
        gateway = "fd00:d0c::1";
      }
    ];
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a restoration of docker is a boolean, never a text";
    outcome = setting_variants { restoration = "hope"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "docker refuses a pruning with an age that removes volumes";
    outcome =
      map (entry: entry.variant)
        (outcome {
          engine = machine_engine // {
            pruning = {
              volume_removal = true;
              age.milliseconds = 3600000;
            };
          };
        }).errors;
    expectation = [ "type_mismatch" ];
  }
]
