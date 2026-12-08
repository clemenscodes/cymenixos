{
  core,
  emulation,
  packages,
  platform,
}:
let
  inherit (builtins) concatStringsSep;
  inherit (packages)
    closureInfo
    coreutils
    gnugrep
    lib
    nix
    procps
    util-linux
    writeShellApplication
    ;
  inherit (lib) recursiveUpdate;
  inherit (core) permission process;
  inherit (platform.packages) cymenixos;
  inherit (emulation)
    report_invocation
    rest_invocation
    retried_step
    successor_step
    ;
  machine_socket = "unix:/tmp/alice-machine";
  account_socket = "unix:/tmp/alice-account";
  kitty_path = "/home/alice/.config/kitty/kitty.conf";
  search_path = "/home/alice/.config/ripgrep/ripgreprc";
  report_text = text: report_invocation "probe: ${text}";
  machine_text = "machine home in session of alice";
  switch_text = "home of alice switched without privilege";
  account_text = "own home in new session of alice";
  rollback_text = "home of alice rolled back";
  success_text = "machine home in new session of alice";
  package_store_grant = permission.grant permission.resources.package_store [
    "use"
  ] { };
  store_share = recursiveUpdate emulation.host_store_share {
    adapters.nine_p.writes = "memory";
  };
  role_configuration = {
    system = recursiveUpdate emulation.system {
      users.accounts.alice = { };
      storage.shares.store = store_share;
    };
    flavors = {
      default_flavor = "console";
      console = recursiveUpdate emulation.console_flavor {
        applications.terminal.adapter = "kitty";
        package_store.adapter = "nix";
        session.account_services.adapter = "runit";
        services.message_bus.adapter = "dbus";
        security = {
          authentication.stack.adapter = "linux_pam";
          authorization = {
            adapter = "polkit";
            accounts.alice.grants = [ package_store_grant ];
          };
        };
      };
    };
    preferences.alice.applications.terminal.adapters.kitty = {
      remote_control.socket = machine_socket;
    };
  };
  account_configuration = {
    authority = core.authority.account "alice";
    preferences.alice.applications = {
      terminal.adapters.kitty.remote_control.socket = account_socket;
      text.search.adapter = "ripgrep";
      keys.agent.adapter = "gnupg";
    };
  };
  account = platform.account {
    machine = role_configuration;
    configuration = account_configuration;
  };
  account_home = account.homes.console;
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
      echo "error: probe: ripgreprc not owned by alice"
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
    until pgrep --uid alice --exact gpg-agent > /dev/null; do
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
    while pgrep --uid alice --exact gpg-agent > /dev/null; do
      attempt=$((attempt + 1))
      if [ "$attempt" -gt 40 ]; then
        echo "error: probe: key agent still running for alice"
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
  alice_invocation =
    command:
    process.invocation runuser [
      "--login"
      "alice"
      "--command"
      command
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
      if pgrep --quiet --uid alice; then
        exit 1
      fi
      [ ! -e "${platform.paths.runtime_directory}/$(id --user alice)" ]
    '';
  };
  session_end_invocation =
    process.invocation (program_command session_end_program)
      [ ];
  machine_session_command = program_command machine_session;
  machine_session_invocation = alice_invocation machine_session_command;
  account_session_command = program_command account_session;
  account_session_invocation = alice_invocation account_session_command;
  switch_invocation = alice_invocation switch_command;
  rollback_invocation = alice_invocation rollback_command;
  machine_report = report_text machine_text;
  switch_report = report_text switch_text;
  account_report = report_text account_text;
  rollback_report = report_text rollback_text;
  success_report = report_text success_text;
  probe_steps = [
    (successor_step "registration" registration_invocation [ ])
    (retried_step "daemon" socket_probe [ "registration" ])
    (retried_step "machine_session" machine_session_invocation [ ])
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
  machine_configuration = recursiveUpdate role_configuration {
    flavors.console.services.programs.environment_probe = {
      adapter = "plan";
      output = "console";
      steps = probe_steps;
      handoff = rest_invocation;
      rescue = rest_invocation;
    };
  };
  machine = platform.machine machine_configuration;
  account_errors = map core.error.description account.errors;
  quoted_report = text: "\"${text}\"";
  reports = [
    machine_text
    switch_text
    account_text
    rollback_text
  ];
  quoted_reports = concatStringsSep " " (map quoted_report reports);
in
if account.errors != [ ] then
  throw (concatStringsSep "\n" account_errors)
else
  emulation.gate {
    name = "environment";
    inherit machine;
    store_placement = "share";
    report_tag = "environment";
    success_report = "probe: ${success_text}";
    success_commands = ''
      for report in ${quoted_reports}; do
        if ! grep --quiet --text "$report" serial.log; then
          echo "error: environment: report missing: $report"
          exit 1
        fi
      done
    '';
  }
