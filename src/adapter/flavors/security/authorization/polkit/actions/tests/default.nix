{ cymenixos, ... }:
let
  inherit (builtins) elem length;
  inherit (cymenixos.packages) lib;
  actions = import ../. { inherit lib; };
  identities =
    resource_name: kind_name:
    actions.resource_identities { inherit resource_name kind_name; };
  inherit (actions) governed_identities;
in
[
  {
    name = "a reboot is the reboot of logind, also while other sessions run";
    outcome = (identities "power" "power").reboot;
    expectation = [
      "org.freedesktop.login1.reboot"
      "org.freedesktop.login1.reboot-multiple-sessions"
    ];
  }
  {
    name = "to mount removable storage mounts and unlocks through udisks";
    outcome = (identities "removable_storage" "removable_storage").mount;
    expectation = [
      "org.freedesktop.udisks2.filesystem-mount"
      "org.freedesktop.udisks2.encrypted-unlock"
    ];
  }
  {
    name = "to observe the connections needs no action of polkit";
    outcome = (identities "network_connections" "network_connections").observe;
    expectation = [ ];
  }
  {
    name = "to administer the hypervisor is to manage libvirt";
    outcome = (identities "hypervisor" "service_endpoint").administer;
    expectation = [ "org.libvirt.unix.manage" ];
  }
  {
    name = "polkit governs no action of the container engine";
    outcome = identities "container_engine" "service_endpoint";
    expectation = null;
  }
  {
    name = "polkit governs no action of a device kind";
    outcome = identities "graphics" "graphics";
    expectation = null;
  }
  {
    name = "the governed actions name every action of the table once";
    outcome = {
      reboot = elem "org.freedesktop.login1.reboot" governed_identities;
      manage = elem "org.libvirt.unix.manage" governed_identities;
      count = length governed_identities;
    };
    expectation = {
      reboot = true;
      manage = true;
      count = 27;
    };
  }
  {
    name = "the realtime scheduling is the realtime and the high priority of RealtimeKit";
    outcome = identities "realtime_scheduling" "realtime_scheduling";
    expectation.use = [
      "org.freedesktop.RealtimeKit1.acquire-real-time"
      "org.freedesktop.RealtimeKit1.acquire-high-priority"
    ];
  }
]
