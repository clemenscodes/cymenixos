{ cymenixos, ... }:
let
  inherit (builtins)
    filter
    head
    match
    ;
  inherit (cymenixos) filling type;
  node = cymenixos.tree.nodes."flavors/virtualization/containers";
  inherit (node.adapters) podman;
  outcome =
    {
      engine ? { },
      settings ? { },
    }:
    podman.implementation {
      node = filling {
        type = node.port.settings;
        value = engine;
      };
      settings = filling {
        type = podman.settings;
        value = settings;
      };
      dependencies = { };
      contributions = [ ];
      collection = { };
      entries = {
        flavor = "desktop";
        engine = "podman";
      };
      manifest = { };
      context = { };
    };
  machine = {
    engine.authority = "machine";
  };
  pruning_machine.engine = machine.engine // {
    pruning.hour = 4;
  };
  emulating_machine = machine // {
    settings.docker_compatibility = "emulation";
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
  hierarchy = arguments: received_value arguments "base.hierarchy";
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
  account_service =
    head
      (received_value { } "session.account_services").services.login;
  machine_service = head (received_value machine "startup.init").services;
  network_source =
    arguments: file_source arguments "/etc/containers/networks/podman.json";
  file_paths =
    arguments: map (file: file.path) (hierarchy arguments).configuration_files;
  file_source =
    arguments: path:
    let
      path_match = file: file.path == path;
    in
    (head (filter path_match (hierarchy arguments).configuration_files)).source;
  registries_source =
    arguments: file_source arguments "/etc/containers/registries.conf";
  default_settings = filling {
    type = podman.settings;
    value = { };
  };
  account_files = [
    "/etc/containers/policy.json"
    "/etc/containers/registries.conf"
    "/etc/containers/registries.conf.d/000-shortnames.conf"
  ];
  setting_variants =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = podman.settings;
        inherit value;
      }
    );
in
[
  {
    name = "podman of the accounts serves the interface in every account";
    outcome = receiver_keys { };
    expectation = [
      "flavors.(flavor).session.account_services"
      "flavors.(flavor).base.hierarchy"
    ];
  }
  {
    name = "the interface of an account serves at its runtime directory";
    outcome = service_record account_service // {
      inherit (account_service.invocation) environment;
    };
    expectation = {
      name = "podman";
      package = "podman";
      file = "/bin/podman";
      arguments = [
        "system"
        "service"
        "--time"
        "0"
      ];
      environment.PATH = "/usr/bin";
    };
  }
  {
    name = "podman of the accounts states the files of the containers";
    outcome = file_paths { };
    expectation = account_files;
  }
  {
    name = "podman searches docker.io and quay.io for a short name";
    outcome = {
      inherit (default_settings.registries) search;
      file = store_name (registries_source { });
    };
    expectation = {
      search = [
        "docker.io"
        "quay.io"
      ];
      file = "registries.conf";
    };
  }
  {
    name = "the registries of the settings change the file of the registries";
    outcome =
      registries_source { } != registries_source {
        settings.registries.search = [ "registry.example.org" ];
      };
    expectation = true;
  }
  {
    name = "podman of the machine serves the interface through the init";
    outcome = {
      receivers = receiver_keys machine;
      service = service_record machine_service;
    };
    expectation = {
      receivers = [
        "flavors.(flavor).startup.init"
        "flavors.(flavor).network.protection.firewall"
        "flavors.(flavor).base.hierarchy"
      ];
      service = {
        name = "podman";
        package = "podman";
        file = "/bin/podman";
        arguments = [
          "system"
          "service"
          "--time"
          "0"
          "unix:///run/podman/podman.sock"
        ];
      };
    };
  }
  {
    name = "podman of the machine states its default network in its own file";
    outcome = {
      paths = file_paths machine;
      network = store_name (
        file_source machine "/etc/containers/networks/podman.json"
      );
    };
    expectation = {
      paths = account_files ++ [ "/etc/containers/networks/podman.json" ];
      network = "podman.json";
    };
  }
  {
    name = "podman without compatibility offers no command docker";
    outcome = {
      programs = map package_name (hierarchy machine).programs;
      inherit (hierarchy machine) links;
    };
    expectation = {
      programs = [ "podman" ];
      links = [ ];
    };
  }
  {
    name = "podman that emulates docker offers its command and its socket";
    outcome = {
      programs = map package_name (hierarchy emulating_machine).programs;
      inherit (hierarchy emulating_machine) links;
    };
    expectation = {
      programs = [
        "podman"
        "podman-docker"
      ];
      links = [
        {
          path = "/run/docker.sock";
          target = "/run/podman/podman.sock";
        }
      ];
    };
  }
  {
    name = "podman of the machine hands its socket to no account";
    outcome = {
      errors = (outcome machine).errors or [ ];
      groups = (hierarchy machine).groups or [ ];
    };
    expectation = {
      errors = [ ];
      groups = [ ];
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
        arguments = map argument_text task.invocation.arguments;
      };
    expectation = {
      name = "container_pruning_podman";
      package = "podman";
      arguments = [
        "system"
        "prune"
        "--force"
      ];
      time = {
        hour = 4;
        minute = 0;
      };
    };
  }
  {
    name = "podman leaves the pruning of an engine of the accounts to its port";
    outcome = (outcome { engine.pruning = { }; }).errors or [ ];
    expectation = [ ];
  }
  {
    name = "the firewall admits the names of the containers on their bridges";
    outcome = (received_value machine "network.protection.firewall").openings;
    expectation = [
      {
        protocol = "user_datagram_protocol";
        port = 53;
        interface = "podman*";
      }
      {
        protocol = "transmission_control_protocol";
        port = 53;
        interface = "podman*";
      }
    ];
  }
  {
    name = "a compatibility beside absence and emulation is refused";
    outcome = setting_variants { docker_compatibility = "alias"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a registry that is a single text is refused";
    outcome = setting_variants { registries.search = "docker.io"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a setting that podman does not declare is refused";
    outcome = setting_variants { runtime = "crun"; };
    expectation = [ "field_excess" ];
  }
  {
    name = "podman names its bridge podman0 and resolves no names by default";
    outcome =
      (filling {
        type = podman.settings;
        value = { };
      }).network;
    expectation = {
      bridge = "podman0";
      name_resolution = "omission";
    };
  }
  {
    name = "podman of the machine hands its bridge to the firewall";
    outcome =
      map
        (arguments: (received_value arguments "network.protection.firewall").bridges)
        [
          machine
          (machine // { settings.network.bridge = "containers0"; })
        ];
    expectation = [
      [ "podman0" ]
      [ "containers0" ]
    ];
  }
  {
    name = "a bridge, a resolution of names and a subnet change the network";
    outcome = map (arguments: network_source arguments == network_source machine) [
      (machine // { settings.network.bridge = "containers0"; })
      (machine // { settings.network.name_resolution = "activation"; })
      {
        engine = machine.engine // {
          network.subnets = [
            {
              address = "10.89.0.0/16";
              gateway = "10.89.0.1";
            }
          ];
        };
      }
    ];
    expectation = [
      false
      false
      false
    ];
  }
  {
    name = "the default subnet of podman equals the subnet it states";
    outcome =
      network_source machine == network_source {
        engine = machine.engine // {
          network.subnets = [
            {
              address = "10.88.0.0/16";
              gateway = "10.88.0.1";
            }
          ];
        };
      };
    expectation = true;
  }
  {
    name = "a resolution of names that guesses is no state";
    outcome = setting_variants { network.name_resolution = "guess"; };
    expectation = [ "type_mismatch" ];
  }
]
