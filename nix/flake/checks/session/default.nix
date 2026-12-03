{
  core,
  machine_run,
  packages,
  platform,
}:
let
  inherit (builtins) concatStringsSep;
  inherit (packages)
    coreutils
    dbus
    gnugrep
    lib
    procps
    replaceVars
    writeShellApplication
    ;
  inherit (platform.packages) elogind hyprland polkit;
  inherit (core) permission process;
  inherit (permission) condition resources;
  inherit (platform) transition_program;
  inherit (machine_run)
    machine_outcome
    report_invocation
    rest_invocation
    session_output_commands
    successor_step
    ;
  marker_path = "/tmp/cymenixos-hyprland";
  elogind_text = "probe: elogind knows session of alice";
  elogind_report = report_invocation elogind_text;
  state_text = "probe: elogind state only below /run/elogind";
  state_report = report_invocation state_text;
  state_probe = writeShellApplication {
    name = "state-probe";
    text = ''
      if [ ! -d /run/elogind/sessions ]; then
        exit 1
      fi
      if [ -e /run/systemd ]; then
        exit 1
      fi
    '';
  };
  state_invocation = process.invocation "${state_probe}/bin/state-probe" [ ];
  hyprland_report = report_invocation "probe: hyprland running for alice";
  authorization_report = report_invocation "probe: polkit responding";
  action_report = report_invocation "probe: login actions present";
  grant_report = report_invocation "probe: grants of alice effective";
  rights_text = "probe: rights of alice listed by cymenixos";
  rights_report = report_invocation rights_text;
  present_grant =
    resource: actions:
    permission.grant resource actions { condition = condition.presence; };
  alice_grants = [
    (present_grant resources.graphics [ "use" ])
    (present_grant resources.power [ "reboot" ])
  ];
  grant_probe = writeShellApplication {
    name = "grant-probe";
    runtimeInputs = [
      procps
      polkit.bin
    ];
    text = ''
      session_process=$(pgrep --uid alice --oldest Hyprland)
      reboot=org.freedesktop.login1.reboot
      power_off=org.freedesktop.login1.power-off
      pkcheck --action-id "$reboot" --process "$session_process"
      if pkcheck --action-id "$power_off" --process "$session_process"; then
        exit 1
      fi
    '';
  };
  grant_invocation = process.invocation "${grant_probe}/bin/grant-probe" [ ];
  session_condition = "in an active local session";
  rights_lines = [
    (concatStringsSep ", " [
      "cymenixos: account alice: graphics.use"
      "own grant"
      session_condition
      "by session_access_control_list"
    ])
    (concatStringsSep ", " [
      "cymenixos: account alice: power.reboot"
      "own grant"
      session_condition
      "by polkit_rule"
    ])
  ];
  quoted_line = line: "\"${line}\"";
  quoted_rights_lines = concatStringsSep " " (map quoted_line rights_lines);
  rights_probe = writeShellApplication {
    name = "rights-probe";
    runtimeInputs = [
      gnugrep
      transition_program
    ];
    text = ''
      rights=$(cymenixos rights alice)
      echo "$rights"
      for line in ${quoted_rights_lines}; do
        if ! grep --fixed-strings --line-regexp --quiet "$line" <<< "$rights"; then
          exit 1
        fi
      done
    '';
  };
  rights_invocation = process.invocation "${rights_probe}/bin/rights-probe" [ ];
  session_log = "/home/alice/session.log";
  hyprland_configuration = replaceVars ./foreign_code/hyprland.lua {
    touch = "${coreutils}/bin/touch";
    marker = marker_path;
  };
  session_command = concatStringsSep " " [
    "env LIBGL_ALWAYS_SOFTWARE=1"
    "${dbus}/bin/dbus-run-session"
    "${hyprland}/bin/Hyprland --config ${hyprland_configuration}"
    "> ${session_log} 2>&1"
  ];
  marker_test = process.invocation "${coreutils}/bin/test" [
    "-e"
    marker_path
  ];
  elogind_probe = process.invocation "${elogind}/bin/loginctl" [
    "show-user"
    "alice"
  ];
  authorization_probe = process.invocation "${polkit.bin}/bin/pkaction" [
    "--action-id"
    "org.freedesktop.login1.power-off"
  ];
  machine_configuration = desktop: {
    system = lib.recursiveUpdate machine_run.system {
      users.accounts.alice = { };
    };
    flavors = {
      default_flavor = "desktop";
      inherit desktop;
    };
  };
  desktop_base = lib.recursiveUpdate machine_run.console_flavor {
    hardware.graphics.virtio.adapter = "mesa";
    session.login.adapter = "elogind";
    services.message_bus.adapter = "dbus";
    security = {
      authentication.stack.adapter = "linux_pam";
      authorization = {
        adapter = "polkit";
        accounts.alice.grants = alice_grants;
      };
    };
    display.manager = {
      adapter = "greetd";
      automatic_login = {
        account = "alice";
        session = {
          desktop_entry = "hyprland.desktop";
          command = session_command;
        };
      };
    };
  };
  login_machine = platform.machine (machine_configuration desktop_base);
  login_key = "flavors.desktop.session.login";
  login_interface = (machine_outcome login_machine).interfaces.${login_key};
  inherit (login_interface) actions;
  action_probe = process.invocation "${coreutils}/bin/test" [
    "-x"
    actions.suspension
  ];
  probe_steps = [
    (process.step "hyprland" marker_test {
      retry = {
        interval.milliseconds = 250;
        time_bound.milliseconds = 15000;
      };
    })
    (successor_step "hyprland_report" hyprland_report [
      "hyprland"
    ])
    (successor_step "elogind" elogind_probe [ "hyprland_report" ])
    (successor_step "elogind_report" elogind_report [ "elogind" ])
    (successor_step "state" state_invocation [ "elogind_report" ])
    (successor_step "state_report" state_report [ "state" ])
    (successor_step "authorization" authorization_probe [ "state_report" ])
    (successor_step "authorization_report" authorization_report [
      "authorization"
    ])
    (successor_step "actions" action_probe [ "authorization_report" ])
    (successor_step "action_report" action_report [ "actions" ])
    (successor_step "grant" grant_invocation [ "action_report" ])
    (successor_step "grant_report" grant_report [ "grant" ])
    (successor_step "rights" rights_invocation [ "grant_report" ])
    (successor_step "rights_report" rights_report [ "rights" ])
  ];
  desktop_flavor = lib.recursiveUpdate desktop_base {
    services.programs.session_probe = {
      adapter = "plan";
      output = "console";
      steps = probe_steps;
      handoff = rest_invocation;
      rescue = rest_invocation;
    };
  };
  machine = platform.machine (machine_configuration desktop_flavor);
in
machine_run.gate {
  name = "session";
  inherit machine;
  boot_source = "kernel";
  report_tag = "session";
  error_reports = [
    "error: check_children"
    "error: authentication error"
    "unable to start greeter"
  ];
  success_report = rights_text;
  memory = "2048";
  display_arguments = "-vga none -device virtio-vga";
  error_commands = session_output_commands "session" session_log;
}
