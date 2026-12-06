{ cymenixos, ... }:
let
  inherit (builtins) mapAttrs;
  inherit (packages)
    elogind
    writeShellApplication
    writeText
    ;
  inherit (cymenixos)
    adapter
    contribution
    filling
    packages
    ports
    process
    ;
  login = ports.flavors.session.login;
  terminal_login = cymenixos.linux.terminal_login { inherit cymenixos; };
  session_commands = {
    lock = "lock-session";
    suspension = "suspend";
    shutdown = "poweroff";
    restart = "reboot";
    hibernation = "hibernate";
    logout = "terminate-user \"$USER\"";
  };
  session_program =
    name: command:
    let
      program = writeShellApplication {
        name = "session-${name}";
        runtimeInputs = [ elogind ];
        text = "exec loginctl ${command}";
      };
    in
    "${program}/bin/session-${name}";
  session_actions = mapAttrs session_program session_commands;
  account_program = writeShellApplication {
    name = "active-account";
    runtimeInputs = [ elogind ];
    text = ''
      seat_session=$(loginctl show-seat seat0 --property=ActiveSession --value)
      if [ -n "$seat_session" ]; then
        loginctl show-session "$seat_session" --property=Name --value
      fi
    '';
  };
  action_texts = {
    inaction = "ignore";
    power_off = "poweroff";
    reboot = "reboot";
    halt = "halt";
    suspension = "suspend";
    hibernation = "hibernate";
    hybrid_sleep = "hybrid-sleep";
    suspension_then_hibernation = "suspend-then-hibernate";
    lock = "lock";
  };
  default_actions =
    (filling {
      type = login.settings;
      value.actions = { };
    }).actions;
  service = {
    name = "elogind";
    log.name = "elogind";
    invocation = process.invocation "${elogind}/libexec/elogind" [ ];
    dependencies = [ ports.flavors.services.message_bus ];
    readiness = cymenixos.linux.bus_name_readiness "org.freedesktop.login1";
  };
  session_registration = {
    kind = "session_registration";
    kinds.session_registration = { };
  };
  rule_file = rule_name: "${elogind}/lib/udev/rules.d/${rule_name}";
  rule_files = map rule_file [
    "70-power-switch.rules"
    "71-seat.rules"
    "73-seat-late.rules"
  ];
in
adapter {
  port = login;
  name = "elogind";
  receivers = [
    ports.flavors.startup.init
    ports.flavors.services.message_bus
    ports.flavors.hardware.devices
    ports.flavors.security.authentication.stack
    ports.flavors.security.authorization
    ports.flavors.base.hierarchy
  ];
  implementation =
    { node, ... }:
    let
      actions = if node.actions == null then default_actions else node.actions;
      lid_action = action_texts.${actions.lid_switch.machine};
      dock_action = action_texts.${actions.lid_switch.dock};
      power_key_action = action_texts.${actions.power_key};
      configuration = writeText "logind.conf" ''
        [Login]
        HandleLidSwitch=${lid_action}
        HandleLidSwitchDocked=${dock_action}
        HandlePowerKey=${power_key_action}
      '';
      terminal_services = map terminal_login.service node.terminals;
    in
    {
      interface = {
        actions = session_actions;
        presence = {
          device_marker = "uaccess";
          account_program = "${account_program}/bin/active-account";
        };
        runtime_directories = "creation";
        seats = "management";
      };
      contributions = [
        (contribution ports.flavors.startup.init {
          services = [ service ] ++ terminal_services;
        })
        (contribution ports.flavors.services.message_bus {
          providers = [ elogind ];
        })
        (contribution ports.flavors.hardware.devices {
          rules.files = rule_files;
        })
        (contribution ports.flavors.security.authentication.stack {
          services = [ terminal_login.authentication_service ];
          participants = [ session_registration ];
        })
        (contribution ports.flavors.security.authorization {
          providers = [ elogind ];
        })
        (contribution ports.flavors.base.hierarchy {
          programs = [ elogind ];
          configuration_files = [
            {
              path = "/etc/elogind/logind.conf.d/machine.conf";
              source = "${configuration}";
            }
          ];
        })
      ];
    };
}
