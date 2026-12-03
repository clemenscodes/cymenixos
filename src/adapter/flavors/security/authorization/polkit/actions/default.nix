{ lib }:
let
  inherit (builtins) attrValues concatLists concatMap;
  inherit (lib) unique;
  login_action = name: "org.freedesktop.login1.${name}";
  session_actions = name: [
    (login_action name)
    (login_action "${name}-multiple-sessions")
  ];
  network_action = name: "org.freedesktop.NetworkManager.${name}";
  storage_action = name: "org.freedesktop.udisks2.${name}";
  time_action = name: "org.freedesktop.timedate1.${name}";
  realtime_action = name: "org.freedesktop.RealtimeKit1.${name}";
  kinds = {
    power = {
      suspend = session_actions "suspend";
      hibernate = session_actions "hibernate";
      reboot = session_actions "reboot";
      power_off = session_actions "power-off";
    };
    removable_storage = {
      mount = map storage_action [
        "filesystem-mount"
        "encrypted-unlock"
      ];
      unmount = map storage_action [
        "filesystem-unmount-others"
        "eject-media"
      ];
      format = [ (storage_action "modify-device") ];
    };
    network_connections = {
      observe = [ ];
      connect = [ (network_action "network-control") ];
      configure = map network_action [
        "settings.modify.system"
        "settings.modify.own"
        "enable-disable-network"
        "enable-disable-wifi"
      ];
    };
    time = {
      observe = [ ];
      set = map time_action [
        "set-time"
        "set-timezone"
        "set-ntp"
      ];
    };
    realtime_scheduling.use = map realtime_action [
      "acquire-real-time"
      "acquire-high-priority"
    ];
    smart_card.use = [
      "org.debian.pcsc-lite.access_pcsc"
      "org.debian.pcsc-lite.access_card"
    ];
  };
  endpoints.hypervisor = {
    use = [ "org.libvirt.unix.monitor" ];
    administer = [ "org.libvirt.unix.manage" ];
  };
  tables = attrValues kinds ++ attrValues endpoints;
  identity_lists = concatMap attrValues tables;
in
{
  governed_identities = unique (concatLists identity_lists);
  resource_identities =
    {
      resource_name,
      kind_name,
    }:
    if kind_name == "service_endpoint" then
      endpoints.${resource_name} or null
    else
      kinds.${kind_name} or null;
}
