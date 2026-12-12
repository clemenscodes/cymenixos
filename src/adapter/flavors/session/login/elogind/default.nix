{ cymenixos, ... }:
let
  inherit (builtins) mapAttrs;
  inherit (packages)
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
    structure
    type
    ;
  inherit (structure) field;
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
    elogind: name: command:
    let
      program = writeShellApplication {
        name = "session-${name}";
        runtimeInputs = [ elogind ];
        text = "exec loginctl ${command}";
      };
    in
    "${program}/bin/session-${name}";
  account_program =
    elogind:
    writeShellApplication {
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
  service = elogind: {
    name = "elogind";
    log.name = "elogind";
    invocation = process.invocation "${elogind}/libexec/elogind" [ ];
    dependencies = [ ports.flavors.services.message_bus ];
    readiness = cymenixos.linux.bus_name_readiness "org.freedesktop.login1";
  };
  session_registration = elogind: {
    kind = "session_registration";
    kinds.session_registration = { };
    module = "${elogind}/lib/security/pam_elogind.so";
  };
  rule_names = [
    "70-power-switch.rules"
    "71-seat.rules"
    "73-seat-late.rules"
  ];
  rule_files =
    elogind:
    let
      rule_file = rule_name: "${elogind}/lib/udev/rules.d/${rule_name}";
    in
    map rule_file rule_names;
  configuration_text = actions: ''
    [Login]
    HandleLidSwitch=${action_texts.${actions.lid_switch.machine}}
    HandleLidSwitchDocked=${action_texts.${actions.lid_switch.dock}}
    HandlePowerKey=${action_texts.${actions.keys.power}}
    HandleSuspendKey=${action_texts.${actions.keys.suspension}}
    HandleHibernateKey=${action_texts.${actions.keys.hibernation}}
    HandleRebootKey=${action_texts.${actions.keys.reboot}}
    IdleAction=${action_texts.${actions.idle.action}}
    IdleActionSec=${toString actions.idle.delay.milliseconds}ms
  '';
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
  settings = structure "elogind" {
    package = field type.derivation { default = packages.elogind; };
  };
  implementation =
    { node, settings, ... }:
    let
      elogind = settings.package;
      actions = if node.actions == null then default_actions else node.actions;
      configuration = writeText "logind.conf" (configuration_text actions);
      terminal_services = map terminal_login.service node.terminals;
      session_actions = mapAttrs (session_program elogind) session_commands;
    in
    {
      interface = {
        actions = session_actions;
        presence = {
          device_marker = "uaccess";
          account_program = "${account_program elogind}/bin/active-account";
        };
        runtime_directories = "creation";
        seats = "management";
      };
      contributions = [
        (contribution ports.flavors.startup.init {
          services = [ (service elogind) ] ++ terminal_services;
        })
        (contribution ports.flavors.services.message_bus {
          providers = [ elogind ];
        })
        (contribution ports.flavors.hardware.devices {
          rules.files = rule_files elogind;
        })
        (contribution ports.flavors.security.authentication.stack {
          services = [ terminal_login.authentication_service ];
          participants = [ (session_registration elogind) ];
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
