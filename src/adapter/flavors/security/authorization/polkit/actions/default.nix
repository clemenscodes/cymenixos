{ lib }:
let
  inherit (builtins) attrValues concatLists concatMap;
  inherit (lib) unique;
  login_action = name: "org.freedesktop.login1.${name}";
  session_actions = name: [
    (login_action name)
    (login_action "${name}-multiple-sessions")
  ];
  time_action = name: "org.freedesktop.timedate1.${name}";
  kinds = {
    power = {
      suspend = session_actions "suspend";
      hibernate = session_actions "hibernate";
      reboot = session_actions "reboot";
      power_off = session_actions "power-off";
    };
    network_connections.observe = [ ];
    time = {
      observe = [ ];
      set = map time_action [
        "set-time"
        "set-timezone"
        "set-ntp"
      ];
    };
  };
  identity_lists = concatMap attrValues (attrValues kinds);
in
{
  governed_identities = unique (concatLists identity_lists);
  resource_identities = kind_name: kinds.${kind_name} or null;
}
