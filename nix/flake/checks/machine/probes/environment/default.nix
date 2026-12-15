{
  closureInfo,
  core,
  coreutils,
  emulation,
  gnugrep,
  nix,
  platform,
  procps,
  util-linux,
  writeShellApplication,
  account_home,
}:
let
  inherit (core) process;
  inherit (platform.packages) cymenixos elogind;
  login_service_probe = process.invocation "${elogind}/bin/loginctl" [
    "list-sessions"
  ];
  inherit (emulation)
    login_service_wait
    probe_step
    probe_summary
    rest_invocation
    ;
  machine_socket = "unix:/tmp/carol-machine";
  account_socket = "unix:/tmp/carol-account";
  kitty_path = "/home/carol/.config/kitty/kitty.conf";
  search_path = "/home/carol/.config/ripgrep/ripgreprc";
  machine_text = "machine home in session of carol";
  switch_text = "home of carol switched without privilege";
  account_text = "own home in new session of carol";
  rollback_text = "home of carol rolled back";
  success_text = "machine home in new session of carol";
  registration = closureInfo {
    rootPaths = [
      account_home
    ];
  };
  registration_program = writeShellApplication {
    name = "registration";
    runtimeInputs = [ nix ];
    text = ''
      nix-store --load-db < "${registration}/registration"
    '';
  };
  search_presence_check = ''
    if [ "''${RIPGREP_CONFIG_PATH-}" != "${search_path}" ]; then
      echo "error: probe: RIPGREP_CONFIG_PATH missing in session"
      exit 1
    fi
    if [ ! -O "${search_path}" ]; then
      echo "error: probe: ripgreprc not owned by carol"
      exit 1
    fi
  '';
  search_absence_check = ''
    if [ -n "''${RIPGREP_CONFIG_PATH-}" ]; then
      echo "error: probe: RIPGREP_CONFIG_PATH present in session"
      exit 1
    fi
    if [ -e "${search_path}" ]; then
      echo "error: probe: ripgreprc kept in home"
      exit 1
    fi
  '';
  agent_presence_check = ''
    attempt=0
    until pgrep --uid carol --exact gpg-agent > /dev/null; do
      attempt=$((attempt + 1))
      if [ "$attempt" -gt 100 ]; then
        echo "error: probe: key agent of home not running"
        exit 1
      fi
      sleep 0.1
    done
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
  account_session =
    session_program "account-session" account_socket search_presence_check
      agent_presence_check;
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
  cymenixos_command = "${cymenixos}/bin/cymenixos";
  switch_command = "${cymenixos_command} home switch ${account_home}";
  rollback_command = "${cymenixos_command} home roll-back";
  registration_command = program_command registration_program;
  registration_invocation = process.invocation registration_command [ ];
  socket_probe = process.invocation "${coreutils}/bin/test" [
    "-S"
    "/nix/var/nix/daemon-socket/socket"
  ];
  session_end_program = writeShellApplication {
    name = "session-end";
    runtimeInputs = [
      coreutils
      procps
    ];
    text = ''
      if pgrep --quiet --uid carol; then
        exit 1
      fi
      [ ! -e "${platform.paths.runtime_directory}/$(id --user carol)" ]
    '';
  };
  session_end_invocation =
    process.invocation (program_command session_end_program)
      [ ];
  machine_session_command = program_command machine_session;
  machine_session_invocation = carol_invocation machine_session_command;
  account_session_command = program_command account_session;
  account_session_invocation = carol_invocation account_session_command;
  switch_invocation = carol_invocation switch_command;
  rollback_invocation = carol_invocation rollback_command;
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
    (record registration_invocation "home of carol registered in the store" 0)
    (record socket_probe "socket of the store ready" 15000)
    (record login_service_wait "login service on the bus" 15000)
    (record login_service_probe "sessions of the login service listed" 0)
    (record machine_session_invocation machine_text 15000)
    (record switch_invocation switch_text 0)
    (record account_session_invocation account_text 0)
    (record rollback_invocation rollback_text 0)
    (record session_end_invocation "session of carol ended" 15000)
    (record machine_session_invocation success_text 0)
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
