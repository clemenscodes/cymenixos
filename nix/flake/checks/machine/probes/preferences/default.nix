{
  core,
  coreutils,
  gnugrep,
  emulation,
  util-linux,
  writeShellApplication,
}:
let
  inherit (core) process;
  inherit (emulation)
    account_process_probe
    probe_retry_bound
    probe_step
    probe_summary
    rest_invocation
    ;
  socket = "unix:/tmp/alice";
  configuration_path = "/home/alice/.config/kitty/kitty.conf";
  absence_text = "key agent of alice absent for bob";
  publication_probe = process.invocation "${coreutils}/bin/test" [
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
  ledger = "/run/preferences-probe-failures";
  step =
    invocation: expectation: retry_bound:
    probe_step {
      inherit
        ledger
        invocation
        expectation
        retry_bound
        ;
    };
  record = invocation: expectation: retry_bound: {
    inherit invocation expectation retry_bound;
  };
  records = [
    (record publication_probe "kitty configuration in home of alice"
      probe_retry_bound
    )
    (record ownership_probe "kitty configuration owned by alice" 0)
    (record preference_probe "socket of alice preferred" 0)
    (record agent_probe "key agent of alice running" probe_retry_bound)
    (record bus_probe "session bus of bob running" probe_retry_bound)
    (record absence_probe absence_text 0)
  ];
  record_step =
    stated: step stated.invocation stated.expectation stated.retry_bound;
  probe_invocations = map record_step records ++ [ (probe_summary ledger) ];
in
{
  inherit socket;
  inherit ledger records;
  program = {
    adapter = "shell";
    output = "console";
    invocations = probe_invocations;
    handoff = rest_invocation;
    rescue = rest_invocation;
  };
}
