{ cymenixos, ... }:
let
  inherit (cymenixos.linux.structures) channels;
  inherit (cymenixos.linux) account_homes field_values invocation_program;
  inherit (builtins)
    any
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
    linux-pam
    pam_rundir
    runit
    util-linux
    writeShellApplication
    writeText
    ;
  inherit (lib)
    concatLines
    concatMapStrings
    escapeShellArg
    optional
    splitString
    unique
    ;
  key_account = key: head (splitString "." key);
  inherit (cymenixos)
    adapter
    error
    packages
    ports
    process
    type
    ;
  definition_directories = {
    machine = "/etc/account-services/machine";
    account = "/etc/account-services/account";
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
  run_entry = service: invocation: {
    name = "run";
    path = invocation_program.executable {
      name = "run";
      invocations = cymenixos.linux.absent_pools.presence_invocations {
        inherit (service) name invocation;
        paths = service.paths or [ ];
        service_control = "${runit}/bin/sv";
      };
      handoff = invocation;
    };
  };
  restart_delay = writeShellApplication {
    name = "account-service-restart-delay";
    runtimeInputs = [ coreutils ];
    runtimeEnv.RESTART_DELAY = "5";
    text = readFile ./finish.sh;
  };
  finish_entry = {
    name = "finish";
    path = "${restart_delay}/bin/account-service-restart-delay";
  };
  service_definition =
    service:
    linkFarm "account-service-${service.name}" [
      (run_entry service (home_invocation service.invocation))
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
      (run_entry service (session_invocation (home_invocation service.invocation)))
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
    login = field_values [ "session" "services" "login" ] homes;
    graphical_session = field_values [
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
      inherit (service) dependencies awaited_ports log;
      dependency_keys = map dependency_key dependencies;
      awaited_keys = map dependency_key awaited_ports;
      readiness_variant = service.readiness.variant;
      dependency_error = error.mismatch.type {
        path = service_path ++ [ "dependencies" ];
        expectation =
          "a service of an account without dependencies, " + "which runit cannot realize";
        finding = "the dependencies ${concatStringsSep ", " dependency_keys}";
      };
      awaited_port_error = error.mismatch.type {
        path = service_path ++ [ "awaited_ports" ];
        expectation =
          "a service of an account without awaited ports, "
          + "which runit cannot realize";
        finding = "the awaited ports ${concatStringsSep ", " awaited_keys}";
      };
      log_error = error.mismatch.type {
        path = service_path ++ [ "log" ];
        expectation =
          "a service of an account without a log, " + "which runit cannot retain";
        finding = "the log ${log.name}";
      };
      readiness_error = error.mismatch.type {
        path = service_path ++ [ "readiness" ];
        expectation =
          "a service of an account that is ready once it runs, "
          + "the one readiness runit realizes";
        finding = readiness_variant;
      };
    in
    optional (dependencies != [ ]) dependency_error
    ++ optional (awaited_ports != [ ]) awaited_port_error
    ++ optional (readiness_variant != "execution") readiness_error
    ++ optional (log != null) log_error;
  service_presence =
    preferences: account_name:
    let
      services = account_services preferences.${account_name};
    in
    services.login ++ services.graphical_session != [ ];
  runtime_reference = "\${XDG_RUNTIME_DIR}";
  shell_piece = piece: if piece == "" then "" else escapeShellArg piece;
  shell_value =
    value:
    concatStringsSep "\"$XDG_RUNTIME_DIR\"" (
      map shell_piece (splitString runtime_reference value)
    );
  variable_line =
    variables: name: "  export ${name}=${shell_value variables.${name}}";
  bus_variable_lines =
    session:
    let
      variable_lines = map (variable_line session.variables) (
        attrNames session.variables
      );
    in
    [
      "export_bus_variables() {"
      "  :"
    ]
    ++ variable_lines
    ++ [ "}" ];
  bus_activation_lines =
    session:
    let
      bus_activation = invocation_program.executable {
        name = "bus-activation";
        handoff = session.activation;
      };
      socket_value = shell_value "${runtime_reference}/${session.socket}";
    in
    [
      "bus_socket=${socket_value}"
      "bus_activation() {"
      "  until [ -S \"$bus_socket\" ]; do"
      "    sleep 0.05"
      "  done"
      "  export_bus_variables"
      "  ${bus_activation}"
      "}"
    ];
  absent_variable_lines = [
    "export_bus_variables() {"
    "  :"
    "}"
  ];
  absent_activation_lines = [
    "bus_socket=\"\""
    "bus_activation() {"
    "  :"
    "}"
  ];
  environment_line =
    variables: name: "${name} DEFAULT=\"${variables.${name}}\"\n";
  bus_environment =
    session:
    writeText "account-services-environment.conf" (
      concatMapStrings (environment_line session.variables) (
        attrNames session.variables
      )
    );
  session_start =
    bus_lines:
    writeShellApplication {
      name = "graphical-session-services";
      runtimeInputs = [
        runit
        coreutils
      ];
      text = concatLines (
        bus_lines ++ [ (readFile ./graphical_session_services.sh) ]
      );
    };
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
      "home_definitions=${definition_directories.home}"
      (readFile ./account_services.sh)
    ];
  };
  account_session_program =
    variable_lines:
    writeShellApplication {
      name = "account-session";
      runtimeInputs = [
        account_services_program
        coreutils
        runit
        util-linux
      ];
      excludeShellChecks = [ "SC1091" ];
      text = concatLines (variable_lines ++ [ (readFile ./account_session.sh) ]);
    };
  supervision_program =
    session_program:
    writeShellApplication {
      name = "account-supervision";
      runtimeInputs = [
        coreutils
        util-linux
      ];
      text = concatLines [
        "runtime_root=${cymenixos.linux.paths.runtime_directory}"
        "session_program=${session_program}/bin/account-session"
        "environment_program=${coreutils}/bin/env"
        (readFile ./account_supervision.sh)
      ];
    };
  supervision_service = supervision: account_name: {
    name = "account_services_${account_name}";
    log.name = "account_services_${account_name}";
    invocation = process.invocation "${supervision}/bin/account-supervision" [
      account_name
    ];
  };
  synchronization_invocation =
    account_name:
    process.invocation "${util-linux}/bin/setpriv" [
      "--reuid"
      account_name
      "--regid"
      account_name
      "--init-groups"
      "--reset-env"
      "${account_services_program}/bin/account-services"
    ];
in
adapter {
  port = ports.flavors.session.account_services;
  name = "runit";
  kernel_interfaces = [ "linux" ];
  realizations = [
    "services"
    "authentication"
    "root"
  ];
  required_realizations = [
    "authentication"
    "root"
  ];
  dependencies = {
    message_bus = type.option (type.adapter ports.flavors.services.message_bus);
    realizations = {
      account_services = type.realizations "account_services" channels.account_services;
      home = type.realizations "home" channels.home;
      login = type.realizations "login" channels.login;
    };
  };
  implementation =
    { dependencies, ... }:
    let
      inherit (dependencies) message_bus;
      preferences = account_homes dependencies.realizations.home;
      receptions = cymenixos.linux.offer_values dependencies.realizations.account_services;
      bus_presence = message_bus != null;
      inherit (message_bus) session;
      variable_lines =
        if bus_presence then bus_variable_lines session else absent_variable_lines;
      activation_lines =
        if bus_presence then bus_activation_lines session else absent_activation_lines;
      session_program = session_start (variable_lines ++ activation_lines);
      session_supervision = supervision_program (
        account_session_program variable_lines
      );
      runtime_directory_creation = offer: offer.value.runtime_directory_creation;
      runtime_directory_omission =
        !(any runtime_directory_creation dependencies.realizations.login);
      machine_services = {
        login = field_values [ "services" "login" ] receptions;
        graphical_session = field_values [
          "services"
          "graphical_session"
        ] receptions;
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
      supervised_accounts = unique (map key_account account_names);
      directory_participants = optional runtime_directory_omission {
        kind = "runtime_directory";
        modules.pam.path = "${pam_rundir}/lib/security/pam_rundir.so";
      };
      environment_participants = optional bus_presence {
        kind = "session_environment";
        modules.pam = {
          path = "${linux-pam}/lib/security/pam_env.so";
          arguments = [
            "conffile=${bus_environment session}"
            "readenv=0"
          ];
        };
      };
      participants = directory_participants ++ environment_participants;
      stack_realizations = optional (participants != [ ]) {
        inherit participants;
      };
    in
    {
      errors = machine_errors ++ concatMap account_errors account_names;
      interface = {
        inherit service_directories;
        realization = {
          services = [
            {
              services = map (supervision_service session_supervision) supervised_accounts;
            }
          ];
          authentication = stack_realizations;
          root = [
            {
              programs = [
                runit
                session_program
              ];
              configuration_files = [
                {
                  path = definition_directories.machine;
                  source = "${definitions}";
                }
              ]
              ++ account_files;
              phases.completion = map synchronization_invocation supervised_accounts;
              graphical_session_programs = [
                "${session_program}/bin/graphical-session-services"
              ];
            }
          ];
        };
      };
    };
}
