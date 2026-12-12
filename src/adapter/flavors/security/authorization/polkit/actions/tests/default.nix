{ cymenixos, ... }:
let
  inherit (builtins) elem length;
  inherit (cymenixos.packages) lib;
  actions = import ../. { inherit lib; };
  identities = actions.resource_identities;
  inherit (actions) governed_identities;
in
[
  {
    name = "a reboot is the reboot of logind, also while other sessions run";
    outcome = (identities "power").reboot;
    expectation = [
      "org.freedesktop.login1.reboot"
      "org.freedesktop.login1.reboot-multiple-sessions"
    ];
  }
  {
    name = "to observe the connections needs no action of polkit";
    outcome = (identities "network_connections").observe;
    expectation = [ ];
  }
  {
    name = "polkit governs no action of a service endpoint, whose adapter realizes them";
    outcome = identities "service_endpoint";
    expectation = null;
  }
  {
    name = "polkit governs no action of a device kind";
    outcome = identities "graphics";
    expectation = null;
  }
  {
    name = "the governed actions name every action of the table once";
    outcome = {
      reboot = elem "org.freedesktop.login1.reboot" governed_identities;
      set_time = elem "org.freedesktop.timedate1.set-time" governed_identities;
      count = length governed_identities;
    };
    expectation = {
      reboot = true;
      set_time = true;
      count = 11;
    };
  }
  {
    name =
      "the realtime scheduling, the smart cards, the removable storage and connecting are"
      + " realized by their adapters";
    outcome = {
      realtime_scheduling = identities "realtime_scheduling";
      smart_card = identities "smart_card";
      removable_storage = identities "removable_storage";
      network_connections = identities "network_connections";
    };
    expectation = {
      realtime_scheduling = null;
      smart_card = null;
      removable_storage = null;
      network_connections.observe = [ ];
    };
  }
]
