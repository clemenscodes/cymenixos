{ cymenixos, ... }:
let
  inherit (builtins) elemAt head;
  udhcpc = cymenixos.tree.nodes."flavors/network/connection".adapters.udhcpc;
  outcome =
    networks:
    udhcpc.implementation {
      node = {
        wifi.networks = networks;
        ethernet.networks = { };
        managed_device_kinds = [ "ethernet" ];
      };
      dependencies.network_interfaces = null;
    };
  service = head (head (outcome { }).contributions).value.services;
  waking_outcome = udhcpc.implementation {
    node = {
      wifi.networks = { };
      ethernet.networks = { };
      managed_device_kinds = [ "ethernet" ];
    };
    dependencies.network_interfaces.entries.wired = {
      hardware_address = "52:54:00:12:34:56";
      wake = [ "magic_packet" ];
    };
  };
  waking_contributions = waking_outcome.contributions;
  step_names = steps: map (step: step.name) steps;
in
[
  {
    name =
      "an interface that wakes adds the step network_wake to the activation "
      + "and to the shutdown";
    outcome = {
      shutdown = step_names (head waking_contributions).value.shutdown_steps;
      activation = step_names (elemAt waking_contributions 1).value.steps.transition;
    };
    expectation = {
      shutdown = [ "network_wake" ];
      activation = [ "network_wake" ];
    };
  }
  {
    name = "without an interface that wakes, there is no step of the wake";
    outcome = (head (outcome { }).contributions).value.shutdown_steps;
    expectation = [ ];
  }
  {
    name = "udhcpc starts no client where the port manages no ethernet";
    outcome =
      (head
        (udhcpc.implementation {
          node = {
            wifi.networks = { };
            ethernet.networks = { };
            managed_device_kinds = [ "wifi" ];
          };
          dependencies.network_interfaces = null;
        }).contributions
      ).value.services;
    expectation = [ ];
  }
  {
    name = "udhcpc runs as the service udhcpc of the init";
    outcome = {
      inherit (service) name;
      log = service.log.name;
    };
    expectation = {
      name = "udhcpc";
      log = "udhcpc";
    };
  }
  {
    name = "a wifi network is an error, since udhcpc joins wired networks alone";
    outcome =
      map cymenixos.error.description
        (outcome { home.name = "home"; }).errors;
    expectation = [
      (
        "wifi.networks: expected wired networks alone, which udhcpc joins, "
        + "found a wifi network"
      )
    ];
  }
  {
    name = "a profile of a wired network is an error, since udhcpc joins every wired network";
    outcome =
      map cymenixos.error.description
        (udhcpc.implementation {
          node = {
            wifi.networks = { };
            ethernet.networks.wired = { };
            managed_device_kinds = [ "ethernet" ];
          };
          dependencies.network_interfaces = null;
        }).errors;
    expectation = [
      (
        "ethernet.networks: expected no profile, since udhcpc joins every wired network "
        + "through DHCP, found a profile of a wired network"
      )
    ];
  }
]
