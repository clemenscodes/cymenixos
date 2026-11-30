{
  core,
  ports,
  packages,
  platform,
  ...
}:
let
  inherit (builtins) attrNames mapAttrs;
  inherit (packages)
    elogind
    writeShellApplication
    writeText
    ;
  inherit (core.module_system)
    adapter
    contribution
    structure
    type
    ;
  inherit (structure) field;
  inherit (core) process;
  terminal_login = platform.terminal_login { inherit core packages; };
  session_commands = {
    lock = "lock-session";
    suspension = "suspend";
    shutdown = "poweroff";
    restart = "reboot";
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
  action = type.enumeration (attrNames action_texts);
  lid_switch_settings = structure "elogind lid switch" {
    machine = field action { default = "suspension"; };
    dock = field action { default = "inaction"; };
  };
  action_settings = structure "elogind actions" {
    lid_switch = field lid_switch_settings { default = { }; };
    power_key = field action { default = "power_off"; };
  };
  service = {
    name = "elogind";
    log.name = "elogind";
    invocation = process.invocation "${elogind}/libexec/elogind" [ ];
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
  port = ports.flavors.session.login;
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
    actions = field action_settings { default = { }; };
  };
  implementation =
    { node, settings, ... }:
    let
      inherit (settings) actions;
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
        presence.device_marker = "uaccess";
        runtime_directories = "creation";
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
