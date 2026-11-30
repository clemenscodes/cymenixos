{
  core,
  coreutils,
  gnugrep,
  lib,
  machine_run,
  platform,
  util-linux,
  writeShellApplication,
}:
let
  inherit (core) process;
  inherit (lib) recursiveUpdate;
  inherit (machine_run)
    account_process_probe
    login_program
    report_invocation
    rest_invocation
    retried_step
    successor_step
    ;
  socket = "unix:/tmp/alice";
  configuration_path = "/home/alice/.config/kitty/kitty.conf";
  report_text = text: report_invocation "[PREFERENCES] ${text}";
  placement_report = report_text "the file of kitty is in the home of alice";
  ownership_report = report_text "the file of kitty belongs to alice";
  preference_report = report_text "the socket of alice wins";
  agent_text = "the agent of the keys of alice";
  agent_report = report_text "${agent_text} runs in her session";
  absence_report = report_text "${agent_text} never runs for bob";
  placement_probe = process.invocation "${coreutils}/bin/test" [
    "-f"
    configuration_path
  ];
  ownership_probe = process.invocation "${util-linux}/bin/setpriv" [
    "--reuid"
    "alice"
    "--regid"
    "alice"
    "--init-groups"
    "${coreutils}/bin/test"
    "-O"
    configuration_path
  ];
  preference_probe = process.invocation "${gnugrep}/bin/grep" [
    "--quiet"
    "--fixed-strings"
    "listen_on ${socket}"
    configuration_path
  ];
  absence_program = writeShellApplication {
    name = "agent-absence-probe";
    runtimeInputs = [ coreutils ];
    text = ''
      account_identifier=$(id --user bob)
      service_directory="/run/user/$account_identifier/service"
      if [ ! -e "$service_directory/session_bus/run" ]; then
        exit 1
      fi
      if [ -e "$service_directory/gpg_agent" ]; then
        exit 1
      fi
    '';
  };
  absence_path = "${absence_program}/bin/agent-absence-probe";
  absence_probe = process.invocation absence_path [ ];
  agent_probe = account_process_probe "alice" "gpg-agent";
  bus_probe = account_process_probe "bob" "dbus-daemon";
  probe_steps = [
    (retried_step "placement" placement_probe [ ])
    (successor_step "placement_report" placement_report [ "placement" ])
    (successor_step "ownership" ownership_probe [ "placement_report" ])
    (successor_step "ownership_report" ownership_report [ "ownership" ])
    (successor_step "preference" preference_probe [ "ownership_report" ])
    (successor_step "preference_report" preference_report [ "preference" ])
    (retried_step "agent" agent_probe [ "preference_report" ])
    (successor_step "agent_report" agent_report [ "agent" ])
    (retried_step "bus" bus_probe [ "agent_report" ])
    (successor_step "absence" absence_probe [ "bus" ])
    (successor_step "absence_report" absence_report [ "absence" ])
  ];
  console_flavor = recursiveUpdate machine_run.console_flavor {
    applications.terminal.adapter = "kitty";
    session = {
      login.adapter = "elogind";
      account_services.adapter = "turnstile";
    };
    services = {
      message_bus.adapter = "dbus";
      programs = {
        preferences_probe = {
          adapter = "plan";
          output = "console";
          steps = probe_steps;
          handoff = rest_invocation;
          rescue = rest_invocation;
        };
        alice_login = login_program "alice" "tty2";
        bob_login = login_program "bob" "tty3";
      };
    };
    security = {
      authentication.stack.adapter = "linux_pam";
      authorization.adapter = "polkit";
    };
  };
  machine = platform.machine {
    system = recursiveUpdate machine_run.system {
      users.accounts = {
        alice = { };
        bob = { };
      };
    };
    flavors = {
      default_flavor = "console";
      console = console_flavor;
    };
    preferences.alice.applications = {
      terminal.adapters.kitty.remote_control = { inherit socket; };
      keys.agent.adapter = "gnupg";
    };
  };
in
machine_run.gate {
  name = "preferences";
  inherit machine;
  report_tag = "PREFERENCES";
  success_report = "\\[PREFERENCES\\] ${agent_text} never runs for bob";
  success_commands = ''
    echo "[PREFERENCES] the preferences of alice placed her file of kitty" \
      "in her home, as her own, with her socket, and her agent of keys" \
      "runs in her session and never in the session of bob."
  '';
}
