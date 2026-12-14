{ cymenixos, ... }:
let
  inherit (builtins) mapAttrs;
  inherit (packages)
    writeShellApplication
    writeText
    ;
  inherit (cymenixos)
    adapter
    filling
    packages
    ports
    process
    structure
    type
    ;
  inherit (structure) field;
  login = ports.flavors.session.login;
  terminal_login = cymenixos.tree.families."flavors/session/login/terminal";
  login_service = terminal_login.authentication_service // {
    purpose = "console_login";
  };
  login_action = name: "org.freedesktop.login1.${name}";
  state_program = writeShellApplication {
    name = "elogind-state-probe";
    text = ''
      if [ ! -d /run/elogind/sessions ]; then
        echo "probe: no sessions below /run/elogind"
        exit 1
      fi
      if [ -e /run/systemd ]; then
        echo "probe: /run/systemd present"
        exit 1
      fi
    '';
  };
  state_probe = {
    name = "login_state";
    invocation = process.invocation "${state_program}/bin/elogind-state-probe" [ ];
    expectation = "elogind state only below /run/elogind";
  };
  terminal_probe =
    elogind:
    let
      program = writeShellApplication {
        name = "elogind-terminal-probe";
        runtimeInputs = [ elogind ];
        text = ''
          session_list=$(loginctl --no-legend list-sessions)
          mapfile -t session_lines <<< "$session_list"
          for session_line in "''${session_lines[@]}"; do
            if [ -z "$session_line" ]; then
              continue
            fi
            read -r session _ <<< "$session_line"
            terminal=$(loginctl show-session "$session" --property VTNr --value)
            if [ "$terminal" = 1 ]; then
              exit 0
            fi
          done
          echo "probe: no session on tty1"
          exit 1
        '';
      };
    in
    {
      name = "terminal_session";
      invocation = process.invocation "${program}/bin/elogind-terminal-probe" [ ];
      expectation = "a session on tty1";
    };
  power_identities = {
    suspend = "suspend";
    hibernate = "hibernate";
    reboot = "reboot";
    power_off = "power-off";
  };
  power_realization =
    action_name:
    let
      identity = power_identities.${action_name};
    in
    {
      resource_name = "power";
      actions = [ action_name ];
      action_identities = [
        (login_action identity)
        (login_action "${identity}-multiple-sessions")
      ];
    };
  power_realizations = map power_realization [
    "suspend"
    "hibernate"
    "reboot"
    "power_off"
  ];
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
    readiness = {
      variant = "bus_name";
      bus_name = "org.freedesktop.login1";
    };
  };
  session_registration = elogind: {
    kind = "session_registration";
    modules.pam.path = "${elogind}/lib/security/pam_elogind.so";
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
  action_text =
    action: if action == null then "ignore" else action_texts.${action};
  configuration_text = actions: ''
    [Login]
    HandleLidSwitch=${action_text actions.lid_switch.machine}
    HandleLidSwitchDocked=${action_text actions.lid_switch.dock}
    HandlePowerKey=${action_text actions.keys.power}
    HandleSuspendKey=${action_text actions.keys.suspension}
    HandleHibernateKey=${action_text actions.keys.hibernation}
    HandleRebootKey=${action_text actions.keys.reboot}
    IdleAction=${action_text actions.idle.action}
    IdleActionSec=${toString actions.idle.delay.milliseconds}ms
  '';
in
adapter {
  port = login;
  name = "elogind";
  kernel_interfaces = [ "linux" ];
  realizations = [
    "services"
    "bus"
    "devices"
    "authentication"
    "authorization"
    "root"
    "login"
    "probes"
  ];
  required_realizations = [
    "bus"
    "authentication"
    "authorization"
    "root"
  ];
  settings = structure "elogind" {
    package = field type.derivation { default = packages.elogind; };
    terminals = field (type.list type.text) { default = [ "tty1" ]; };
  };
  implementation =
    { node, settings, ... }:
    let
      elogind = settings.package;
      actions = if node.actions == null then default_actions else node.actions;
      configuration = writeText "logind.conf" (configuration_text actions);
      terminal_services = map terminal_login.service settings.terminals;
      session_actions = mapAttrs (session_program elogind) session_commands;
    in
    {
      interface = {
        actions = session_actions;
        presence.account_program = "${account_program elogind}/bin/active-account";
        seats = true;
        realization = {
          probes = [
            {
              probes = [
                state_probe
                (terminal_probe elogind)
              ];
            }
          ];
          login = [
            {
              device_marker = "uaccess";
              runtime_directory_creation = true;
            }
          ];
          services = [ { services = [ (service elogind) ] ++ terminal_services; } ];
          bus = [ { providers = [ elogind ]; } ];
          devices = [ { rules.files = rule_files elogind; } ];
          authentication = [
            {
              services = [ login_service ];
              participants = [ (session_registration elogind) ];
            }
          ];
          authorization = [
            {
              providers = [ elogind ];
              realizations = power_realizations;
            }
          ];
          root = [
            {
              programs = [ elogind ];
              configuration_files = [
                {
                  path = "/etc/elogind/logind.conf.d/machine.conf";
                  source = "${configuration}";
                }
              ];
            }
          ];
        };
      };
    };
}
