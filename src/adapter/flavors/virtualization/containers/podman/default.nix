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
    contribution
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
  inherit (lib) hasInfix optional;
  inherit (structure) field;
  machine_socket = "/run/podman/podman.sock";
  compatibility_states = type.enumeration [
    "absence"
    "emulation"
  ];
  registries = structure "podman registries" {
    search = field (type.list type.text) {
      default = [
        "docker.io"
        "quay.io"
      ];
    };
  };
  name_resolution_states = type.enumeration [
    "omission"
    "activation"
  ];
  network_settings = structure "podman network" {
    bridge = field type.text { default = "podman0"; };
    name_resolution = field name_resolution_states { default = "omission"; };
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
        dns_enabled = settings.name_resolution == "activation";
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
      hierarchy,
    }:
    let
      pruning_presence = pruning != null;
      task = ports.flavors.virtualization.containers.pruning_task {
        program = "${podman}/bin/podman";
        inherit engine pruning;
      };
      task_contribution = contribution ports.flavors.services.task_scheduler {
        tasks = [ task ];
      };
      task_contributions = optional pruning_presence task_contribution;
      machine_network_file = network_file (network_text network);
      machine_files = hierarchy.configuration_files ++ [ machine_network_file ];
      machine_hierarchy = hierarchy // {
        configuration_files = machine_files;
        links = optional emulation_presence socket_link;
      };
    in
    {
      contributions = task_contributions ++ [
        (contribution ports.flavors.startup.init {
          services = [ (machine_service podman) ];
        })
        (contribution ports.flavors.network.protection.firewall {
          bridges = [ network.settings.bridge ];
          openings = name_openings;
        })
        (contribution ports.flavors.base.hierarchy machine_hierarchy)
      ];
    };
  account_outcome =
    { podman, hierarchy, ... }:
    {
      contributions = [
        (contribution ports.flavors.session.account_services {
          services.login = [ (account_service podman) ];
        })
        (contribution ports.flavors.base.hierarchy hierarchy)
      ];
    };
  outcomes = {
    machine = machine_outcome;
    account = account_outcome;
  };
in
adapter {
  port = ports.flavors.virtualization.containers;
  name = "podman";
  receivers = [
    ports.flavors.services.task_scheduler
    ports.flavors.startup.init
    ports.flavors.network.protection.firewall
    ports.flavors.session.account_services
    ports.flavors.base.hierarchy
  ];
  settings = structure "podman" {
    package = field type.derivation { default = packages.podman; };
    registries = field registries { default = { }; };
    docker_compatibility = field compatibility_states { default = "absence"; };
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
      emulation_presence = settings.docker_compatibility == "emulation";
      docker_command = linkFarm "podman-docker" [
        {
          name = "bin/docker";
          path = "${podman}/bin/podman";
        }
      ];
      search_registries = toJSON settings.registries.search;
      search_line = "unqualified-search-registries = ${search_registries}\n";
      registries_file = writeText "registries.conf" search_line;
      hierarchy = {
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
    in
    outcomes.${node.authority} {
      inherit podman emulation_presence hierarchy;
      network = {
        settings = settings.network;
        inherit (node.network) subnets;
      };
      inherit (node) pruning;
      inherit (entries) engine;
    };
}
