{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    head
    concatMap
    concatStringsSep
    filter
    mapAttrs
    readFile
    ;
  inherit (packages)
    coreutils
    getent
    lib
    linkFarm
    runit
    turnstile
    util-linux
    writeShellApplication
    writeText
    ;
  inherit (lib)
    concatLines
    optional
    splitString
    unique
    ;
  key_account = key: head (splitString "." key);
  inherit (cymenixos)
    adapter
    contribution
    error
    packages
    plan_file
    ports
    process
    type
    ;
  inherit (contribution) values;
  definition_directories = {
    machine = "/etc/turnstile/service";
    account = "/etc/turnstile/account";
    home = ".config/service";
  };
  session_marker = writeText "session" "";
  home_entry = writeShellApplication {
    name = "account-home-entry";
    runtimeInputs = [
      coreutils
      getent
    ];
    text = ''
      account_record=$(getent passwd "$(id --user)")
      account_directory=$(cut --delimiter : --fields 6 <<< "$account_record")
      cd "$account_directory"
      exec "$@"
    '';
  };
  home_invocation =
    invocation:
    invocation
    // {
      program = "${home_entry}/bin/account-home-entry";
      arguments = [
        (process.argument.text invocation.program)
      ]
      ++ invocation.arguments;
    };
  run_entry = invocation: {
    name = "run";
    path = plan_file.executable "run" { handoff = invocation; };
  };
  restart_delay = writeShellApplication {
    name = "account-service-restart-delay";
    runtimeInputs = [ coreutils ];
    text = ''
      exit_status="$1"
      if [ "$exit_status" -gt 0 ]; then
        sleep 5
      fi
    '';
  };
  finish_entry = {
    name = "finish";
    path = "${restart_delay}/bin/account-service-restart-delay";
  };
  service_definition =
    service:
    linkFarm "account-service-${service.name}" [
      (run_entry (home_invocation service.invocation))
      finish_entry
    ];
  session_invocation =
    invocation:
    invocation
    // {
      program = "${runit}/bin/chpst";
      arguments =
        map process.argument.text [
          "-e"
          "env"
          invocation.program
        ]
        ++ invocation.arguments;
    };
  session_service_definition =
    service:
    linkFarm "account-session-service-${service.name}" [
      (run_entry (session_invocation (home_invocation service.invocation)))
      finish_entry
      {
        name = "session";
        path = session_marker;
      }
    ];
  definition_entry = definition: service: {
    inherit (service) name;
    path = definition service;
  };
  service_entry = definition_entry service_definition;
  session_entry = definition_entry session_service_definition;
  definition_farm =
    name: services:
    let
      login_entries = map service_entry services.login;
      session_entries = map session_entry services.graphical_session;
    in
    linkFarm name (login_entries ++ session_entries);
  account_services = homes: {
    login = values [ "session" "services" "login" ] homes;
    graphical_session = values [
      "session"
      "services"
      "graphical_session"
    ] homes;
  };
  account_definitions =
    preferences: account_name:
    let
      services = account_services preferences.${account_name};
    in
    definition_farm "account-services-${account_name}" services;
  account_file = preferences: account_name: {
    path = "${definition_directories.account}/${account_name}";
    source = "${account_definitions preferences account_name}";
  };
  service_list = services: services.login ++ services.graphical_session;
  dependency_key = port: port.key;
  realization_errors =
    path: service:
    let
      service_path = path ++ [ service.name ];
      inherit (service) dependencies log;
      dependency_keys = map dependency_key dependencies;
      readiness_variant = service.readiness.variant;
      dependency_error = error.mismatch.type {
        path = service_path ++ [ "dependencies" ];
        expectation =
          "a service of an account without dependencies, "
          + "which turnstile cannot realize";
        finding = "the dependencies ${concatStringsSep ", " dependency_keys}";
      };
      log_error = error.mismatch.type {
        path = service_path ++ [ "log" ];
        expectation =
          "a service of an account without a log, " + "which turnstile cannot keep";
        finding = "the log ${log.name}";
      };
      readiness_error = error.mismatch.type {
        path = service_path ++ [ "readiness" ];
        expectation =
          "a service of an account that is ready once it runs, "
          + "the one readiness turnstile realizes";
        finding = readiness_variant;
      };
    in
    optional (dependencies != [ ]) dependency_error
    ++ optional (readiness_variant != "execution") readiness_error
    ++ optional (log != null) log_error;
  service_presence =
    preferences: account_name:
    let
      services = account_services preferences.${account_name};
    in
    services.login ++ services.graphical_session != [ ];
  bus_address_lines = ''
    bus_socket="$XDG_RUNTIME_DIR/bus"
    until [ -S "$bus_socket" ]; do
      sleep 0.05
    done
    export DBUS_SESSION_BUS_ADDRESS="unix:path=$bus_socket"'';
  session_start =
    activation_lines:
    writeShellApplication {
      name = "graphical-session-services";
      runtimeInputs = [
        runit
        coreutils
      ];
      text = concatLines (
        [ "bus_activation() {" ]
        ++ activation_lines
        ++ [
          "}"
          (readFile ./graphical_session_services.sh)
        ]
      );
    };
  directory_management_texts = {
    creation = "no";
    omission = "yes";
  };
  daemon_configuration =
    runtime_directories:
    writeText "turnstiled.conf" ''
      backend = runit
      manage_rundir = ${directory_management_texts.${runtime_directories}}
      rundir_path = ${cymenixos.linux.paths.runtime_directory}/%u
      export_dbus_address = yes
      linger = no
    '';
  pause = linkFarm "turnstile-pause" [
    {
      name = "bin/pause";
      path = plan_file.executable "pause" {
        handoff = process.invocation "${coreutils}/bin/sleep" [ "infinity" ];
      };
    }
  ];
  account_services_program = writeShellApplication {
    name = "account-services";
    runtimeInputs = [
      coreutils
      getent
      runit
    ];
    text = concatLines [
      "runtime_root=${cymenixos.linux.paths.runtime_directory}"
      "machine_root=${definition_directories.machine}"
      "account_root=${definition_directories.account}"
      "home_services=${cymenixos.linux.paths.home_services}"
      "home_definitions=${definition_directories.home}"
      (readFile ./account_services.sh)
    ];
  };
  backend_configuration = writeText "runit.conf" ''
    services_dir="$XDG_RUNTIME_DIR/service"
    if [ -r "$HOME/.profile" ]; then
      . "$HOME/.profile"
    fi
    ${coreutils}/bin/mkdir --parents "$services_dir"
    XDG_RUNTIME_DIR="$XDG_RUNTIME_DIR" ${account_services_program}/bin/account-services
  '';
  synchronization_step =
    account_name:
    process.program_step "account_services_${account_name}"
      "${util-linux}/bin/setpriv"
      [
        "--reuid"
        account_name
        "--regid"
        account_name
        "--init-groups"
        "--reset-env"
        "${account_services_program}/bin/account-services"
      ]
      [ "home_${account_name}" ];
  daemon_invocation = process.invocation "${turnstile}/bin/turnstiled" [ ];
  daemon_service = {
    name = "turnstiled";
    log.name = "turnstiled";
    invocation = daemon_invocation // {
      environment.PATH = "${runit}/bin:${coreutils}/bin:${pause}/bin";
    };
  };
in
adapter {
  port = ports.flavors.session.account_services;
  name = "turnstile";
  receivers = [
    ports.flavors.startup.init
    ports.flavors.security.authentication.stack
    ports.flavors.base.hierarchy
  ];
  dependencies.message_bus = type.option (
    type.adapter ports.flavors.services.message_bus
  );
  implementation =
    { contributions, dependencies, ... }:
    let
      inherit (dependencies) preferences login message_bus;
      bus_activation = plan_file.executable "bus-activation" {
        handoff = message_bus.activation;
      };
      activation_lines =
        if message_bus == null then
          [ ":" ]
        else
          [
            bus_address_lines
            "${bus_activation}"
          ];
      session_program = session_start activation_lines;
      runtime_directories =
        if login == null then "omission" else login.runtime_directories;
      machine_services = {
        login = values [ "services" "login" ] contributions;
        graphical_session = values [
          "services"
          "graphical_session"
        ] contributions;
      };
      definitions = definition_farm "account-services" machine_services;
      account_names = attrNames preferences;
      service_accounts = filter (service_presence preferences) account_names;
      account_files = map (account_file preferences) service_accounts;
      service_directory =
        account_name: _: "${account_definitions preferences account_name}";
      service_directories = mapAttrs service_directory preferences;
      account_errors =
        account_name:
        concatMap (realization_errors [
          "preferences"
          account_name
          "services"
        ]) (service_list (account_services preferences.${account_name}));
      machine_errors = concatMap (realization_errors [
        "services"
      ]) (service_list machine_services);
    in
    {
      errors = machine_errors ++ concatMap account_errors account_names;
      interface = { inherit service_directories; };
      contributions = [
        (contribution ports.flavors.startup.init {
          services = [ daemon_service ];
        })
        (contribution ports.flavors.security.authentication.stack {
          participants = [
            {
              kind = "account_services";
              kinds.account_services.daemon_service = "turnstiled";
            }
          ];
        })
        (contribution ports.flavors.base.hierarchy {
          programs = [
            turnstile
            runit
            pause
            session_program
          ];
          configuration_files = [
            {
              path = "/etc/turnstile/turnstiled.conf";
              source = "${daemon_configuration runtime_directories}";
            }
            {
              path = "/etc/turnstile/backend/runit.conf";
              source = "${backend_configuration}";
            }
            {
              path = definition_directories.machine;
              source = "${definitions}";
            }
          ]
          ++ account_files;
          directories = [ { path = "/run/turnstiled"; } ];
          steps.transition = map synchronization_step (
            unique (map key_account account_names)
          );
          graphical_session_programs = [
            "${session_program}/bin/graphical-session-services"
          ];
        })
      ];
    };
}
