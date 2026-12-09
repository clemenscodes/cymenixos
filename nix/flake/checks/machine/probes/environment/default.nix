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
    report_invocation
    rest_invocation
    retried_step
    successor_step
    ;
  machine_socket = "unix:/tmp/carol-machine";
  account_socket = "unix:/tmp/carol-account";
  kitty_path = "/home/carol/.config/kitty/kitty.conf";
  search_path = "/home/carol/.config/ripgrep/ripgreprc";
  report_text = text: report_invocation "probe: ${text}";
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
  machine_report = report_text machine_text;
  switch_report = report_text switch_text;
  account_report = report_text account_text;
  rollback_report = report_text rollback_text;
  success_report = report_text success_text;
  probe_steps = [
    (successor_step "registration" registration_invocation [ ])
    (retried_step "daemon" socket_probe [ "registration" ])
    (retried_step "login_service" login_service_probe [ ])
    (retried_step "machine_session" machine_session_invocation [ "login_service" ])
    (successor_step "machine_report" machine_report [ "machine_session" ])
    (successor_step "switch" switch_invocation [
      "daemon"
      "machine_report"
    ])
    (successor_step "switch_report" switch_report [ "switch" ])
    (successor_step "account_session" account_session_invocation [
      "switch_report"
    ])
    (successor_step "account_report" account_report [ "account_session" ])
    (successor_step "rollback" rollback_invocation [ "account_report" ])
    (successor_step "rollback_report" rollback_report [ "rollback" ])
    (retried_step "session_end" session_end_invocation [ "rollback_report" ])
    (successor_step "rollback_session" machine_session_invocation [
      "session_end"
    ])
    (successor_step "success_report" success_report [ "rollback_session" ])
  ];
in
{
  reports = map (text: "probe: ${text}") [
    machine_text
    switch_text
    account_text
    rollback_text
    success_text
  ];
  program = {
    adapter = "plan";
    output = "console";
    steps = probe_steps;
    handoff = rest_invocation;
    rescue = rest_invocation;
  };
}
