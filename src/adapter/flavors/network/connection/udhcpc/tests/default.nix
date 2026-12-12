{ cymenixos, ... }:
let
  inherit (builtins)
    elem
    elemAt
    filter
    head
    isString
    split
    ;
  udhcpc = cymenixos.tree.nodes."flavors/network/connection".adapters.udhcpc;
  filled_settings = cymenixos.filling {
    type = udhcpc.settings;
    value = { };
  };
  client_lines =
    discovery:
    let
      stated_outcome = udhcpc.implementation {
        node = {
          wifi.networks = { };
          ethernet.networks = { };
          managed_device_kinds = [ "ethernet" ];
        };
        settings = cymenixos.filling {
          type = udhcpc.settings;
          value = { inherit discovery; };
        };
        dependencies = {
          network_interfaces = null;
          name_resolution = null;
        };
      };
      stated_service = head (head stated_outcome.contributions).value.services;
      client_text = (elemAt stated_service.invocation.arguments 2).text;
    in
    filter isString (split "\n" client_text);
  outcome =
    networks:
    udhcpc.implementation {
      node = {
        wifi.networks = networks;
        ethernet.networks = { };
        managed_device_kinds = [ "ethernet" ];
      };
      dependencies.network_interfaces = null;
      settings = filled_settings;
    };
  service = head (head (outcome { }).contributions).value.services;
  waking_outcome = udhcpc.implementation {
    node = {
      wifi.networks = { };
      ethernet.networks = { };
      managed_device_kinds = [ "ethernet" ];
    };
    settings = filled_settings;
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
          settings = filled_settings;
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
          settings = filled_settings;
        }).errors;
    expectation = [
      (
        "ethernet.networks: expected no profile, since udhcpc joins every wired network "
        + "through DHCP, found a profile of a wired network"
      )
    ];
  }
  {
    name = "udhcpc looks for a new interface every five seconds by default";
    outcome = elem "  sleep 5 &" (client_lines { });
    expectation = true;
  }
  {
    name = "a declared interval of the discovery reaches the client";
    outcome = elem "  sleep 0.5 &" (client_lines {
      interval.milliseconds = 500;
    });
    expectation = true;
  }
]
