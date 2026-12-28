{
  core,
  coreutils,
  emulation,
  gnugrep,
  platform,
  procps,
  util-linux,
  writeShellApplication,
}:
let
  inherit (core) process;
  inherit (platform.packages) elogind;
  login_service_probe = process.invocation "${elogind}/bin/loginctl" [
    "list-sessions"
  ];
  inherit (emulation)
    login_service_wait
    probe_retry_bound
    probe_step
    probe_summary
    rest_invocation
    ;
  machine_socket = "unix:/tmp/carol-machine";
  kitty_path = "/home/carol/.config/kitty/kitty.conf";
  search_path = "/home/carol/.config/ripgrep/ripgreprc";
  machine_text = "machine home in session of carol";
  search_absence_check = ''
    if [ -n "''${RIPGREP_CONFIG_PATH-}" ]; then
      echo "error: probe: RIPGREP_CONFIG_PATH present in session"
      exit 1
    fi
    if [ -e "${search_path}" ]; then
      echo "error: probe: ripgreprc retained in home"
      exit 1
    fi
  '';
  agent_absence_check = ''
    if [ -e "$XDG_RUNTIME_DIR/service/gpg_agent" ]; then
      echo "error: probe: key agent still in session"
      exit 1
    fi
    attempt=0
    while pgrep --uid carol --exact gpg-agent > /dev/null; do
      attempt=$((attempt + 1))
      if [ "$attempt" -gt 40 ]; then
        echo "error: probe: key agent still running for carol"
        exit 1
      fi
      sleep 0.1
    done
  '';
  session_program =
    name: socket: search_check: agent_check:
    writeShellApplication {
      inherit name;
      runtimeInputs = [
        coreutils
        gnugrep
        procps
      ];
      text = ''
        if ! grep --quiet --fixed-strings "listen_on ${socket}" "${kitty_path}"
        then
          echo "error: probe: kitty not listening on ${socket}"
          exit 1
        fi
        ${search_check}
        ${agent_check}
      '';
    };
  machine_session =
    session_program "machine-session" machine_socket search_absence_check
      agent_absence_check;
  runuser = "${util-linux}/bin/runuser";
  carol_invocation =
    command:
    process.invocation "${util-linux}/bin/script" [
      "--quiet"
      "--return"
      "--command"
      "${runuser} --login carol --command '${command}'"
      "/dev/null"
    ];
  program_command = program: "${program}/bin/${program.name}";
  machine_session_command = program_command machine_session;
  machine_session_invocation = carol_invocation machine_session_command;
  ledger = "/run/environment-probe-failures";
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
    (record login_service_wait "login service on the bus" probe_retry_bound)
    (record login_service_probe "sessions of the login service listed" 0)
    (record machine_session_invocation machine_text probe_retry_bound)
  ];
  record_step =
    stated: step stated.invocation stated.expectation stated.retry_bound;
  probe_invocations = map record_step records ++ [ (probe_summary ledger) ];
in
{
  inherit ledger records;
  program = {
    adapter = "shell";
    output = "console";
    invocations = probe_invocations;
    handoff = rest_invocation;
    rescue = rest_invocation;
  };
}
