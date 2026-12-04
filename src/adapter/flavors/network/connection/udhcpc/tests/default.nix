{ cymenixos, ... }:
let
  inherit (builtins) head;
  udhcpc = cymenixos.tree.nodes."flavors/network/connection".adapters.udhcpc;
  outcome =
    networks:
    udhcpc.implementation {
      node.wifi.networks = networks;
    };
  service = head (head (outcome { }).contributions).value.services;
in
[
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
]
