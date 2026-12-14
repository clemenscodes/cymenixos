{ cymenixos, ... }:
let
  inherit (builtins)
    any
    fromJSON
    readFile
    toJSON
    ;
  inherit (cymenixos)
    adapter
    error
    packages
    ports
    process
    structure
    type
    ;
  inherit (cymenixos.packages)
    containers-shortnames
    lib
    linkFarm
    skopeo
    writeText
    ;
  inherit (lib) hasInfix optional optionals;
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
    finding = "an age, which podman system prune applies to no volume";
  };
  age_errors =
    pruning:
    let
      age_presence = pruning != null && pruning.age != null;
      volume_removal = pruning != null && pruning.volume_removal;
    in
    optional (age_presence && volume_removal) age_error;
  machine_socket = "/run/podman/podman.sock";
  registries = structure "podman registries" {
    search = field (type.list type.text) {
      default = [
        "docker.io"
        "quay.io"
      ];
    };
  };
  network_settings = structure "podman network" {
    bridge = field type.text { default = "podman0"; };
    name_resolution = field type.boolean { default = false; };
  };
  default_subnets = [
    {
      address = "10.88.0.0/16";
      gateway = "10.88.0.1";
    }
  ];
  base_network = fromJSON (readFile ./foreign_code/podman.json);
  network_subnet = subnet: {
    subnet = subnet.address;
    inherit (subnet) gateway;
  };
  version_six_presence = subnet: hasInfix ":" subnet.address;
  network_text =
    { settings, subnets }:
    let
      engine_subnets = if subnets == [ ] then default_subnets else subnets;
    in
    toJSON (
      base_network
      // {
        dns_enabled = settings.name_resolution;
        ipv6_enabled = any version_six_presence engine_subnets;
        network_interface = settings.bridge;
        subnets = map network_subnet engine_subnets;
      }
    );
  network_file = text: {
    path = "/etc/containers/networks/podman.json";
    source = "${writeText "podman.json" text}";
  };
  name_opening = protocol: {
    inherit protocol;
    port = 53;
    interface = "podman*";
  };
  name_openings = map name_opening [
    "user_datagram_protocol"
    "transmission_control_protocol"
  ];
  socket_link = {
    path = "/run/docker.sock";
    target = machine_socket;
  };
  service_invocation =
    podman: addresses:
    process.invocation "${podman}/bin/podman" (
      [
        "system"
        "service"
        "--time"
        "0"
      ]
      ++ addresses
    );
  machine_service = podman: {
    name = "podman";
    log.name = "podman";
    invocation = service_invocation podman [ "unix://${machine_socket}" ];
  };
  account_service = podman: {
    name = "podman";
    invocation = service_invocation podman [ ] // {
      environment.PATH = "/usr/bin";
    };
  };
  machine_outcome =
    {
      podman,
      engine,
      pruning,
      emulation_presence,
      network,
      root_work,
    }:
    let
      pruning_presence = pruning != null;
      task = pruning_task {
        program = "${podman}/bin/podman";
        inherit engine pruning;
      };
      task_realization = {
        tasks = [ task ];
      };
      task_realizations = optional pruning_presence task_realization;
      machine_network_file = network_file (network_text network);
      machine_files = root_work.configuration_files ++ [ machine_network_file ];
      machine_root_work = root_work // {
        configuration_files = machine_files;
        links = optional emulation_presence socket_link;
      };
    in
    {
      interface.realization = {
        tasks = task_realizations;
        services = [
          {
            services = [ (machine_service podman) ];
          }
        ];
        firewall = [
          {
            bridges = [ network.settings.bridge ];
            openings = name_openings;
          }
        ];
        root = [ machine_root_work ];
      };
    };
  account_outcome =
    { podman, root_work, ... }:
    {
      interface.realization = {
        account_services = [
          {
            services.login = [ (account_service podman) ];
          }
        ];
        root = [ root_work ];
      };
    };
  outcomes = {
    machine = machine_outcome;
    account = account_outcome;
  };
in
adapter {
  port = ports.flavors.virtualization.containers;
  name = "podman";
  kernel_interfaces = [ "linux" ];
  realizations = [
    "tasks"
    "services"
    "firewall"
    "account_services"
    "root"
  ];
  required_realizations = [ "root" ];
  settings = structure "podman" {
    package = field type.derivation { default = packages.podman; };
    registries = field registries { default = { }; };
    docker_compatibility = field type.boolean { default = false; };
    network = field network_settings { default = { }; };
  };
  implementation =
    {
      node,
      settings,
      entries,
      ...
    }:
    let
      podman = settings.package;
      emulation_presence = settings.docker_compatibility;
      docker_command = linkFarm "podman-docker" [
        {
          name = "bin/docker";
          path = "${podman}/bin/podman";
        }
      ];
      search_registries = toJSON settings.registries.search;
      search_line = "unqualified-search-registries = ${search_registries}\n";
      registries_file = writeText "registries.conf" search_line;
      root_work = {
        programs = [ podman ] ++ optional emulation_presence docker_command;
        configuration_files = [
          {
            path = "/etc/containers/policy.json";
            source = "${skopeo.policy}/default-policy.json";
          }
          {
            path = "/etc/containers/registries.conf";
            source = "${registries_file}";
          }
          {
            path = "/etc/containers/registries.conf.d/000-shortnames.conf";
            source = "${containers-shortnames.shortnames}";
          }
        ];
      };
      outcome = outcomes.${node.authority} {
        inherit podman emulation_presence root_work;
        network = {
          settings = settings.network;
          inherit (node.network) subnets;
        };
        inherit (node) pruning;
        inherit (entries) engine;
      };
    in
    outcome // { errors = age_errors node.pruning; };
}
