{
  core,
  ports,
  packages,
  plan_file,
  platform,
  ...
}:
let
  inherit (builtins) attrNames filter readFile;
  inherit (packages)
    coreutils
    linkFarm
    runit
    turnstile
    writeShellApplication
    writeText
    ;
  inherit (core.module_system) adapter contribution;
  inherit (contribution) values;
  inherit (core) process;
  definition_directories = {
    machine = "/etc/turnstile/service";
    account = "/etc/turnstile/account";
    home = ".config/service";
  };
  session_marker = writeText "session" "";
  run_entry = invocation: {
    name = "run";
    path = plan_file.executable "run" { handoff = invocation; };
  };
  service_definition =
    service:
    linkFarm "account-service-${service.name}" [
      (run_entry service.invocation)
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
      (run_entry (session_invocation service.invocation))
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
  account_file =
    preferences: account_name:
    let
      services = account_services preferences.${account_name};
      definitions = definition_farm "account-services-${account_name}" services;
    in
    {
      path = "${definition_directories.account}/${account_name}";
      source = "${definitions}";
    };
  service_presence =
    preferences: account_name:
    let
      services = account_services preferences.${account_name};
    in
    services.login ++ services.graphical_session != [ ];
  session_start = writeShellApplication {
    name = "graphical-session-services";
    runtimeInputs = [
      runit
      coreutils
    ];
    text = readFile ./graphical_session_services.sh;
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
      rundir_path = /run/user/%u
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
  backend_configuration = writeText "runit.conf" ''
    services_dir="$XDG_RUNTIME_DIR/service"
    if [ -r "$HOME/.profile" ]; then
      . "$HOME/.profile"
    fi
    ${coreutils}/bin/mkdir --parents "$services_dir"
    for definition in ${definition_directories.machine}/* \
      ${definition_directories.account}/"$USER"/* \
      "$HOME"/${definition_directories.home}/*; do
      if [ -e "$definition/run" ]; then
        name=$(${coreutils}/bin/basename "$definition")
        ${coreutils}/bin/mkdir --parents "$services_dir/$name" \
          "$XDG_RUNTIME_DIR/supervise.$name"
        ${coreutils}/bin/ln --symbolic --force "$definition/run" \
          "$services_dir/$name/run"
        ${coreutils}/bin/ln --symbolic --force --no-dereference \
          "$XDG_RUNTIME_DIR/supervise.$name" "$services_dir/$name/supervise"
        if [ -e "$definition/session" ]; then
          ${coreutils}/bin/touch "$services_dir/$name/down"
          ${coreutils}/bin/ln --symbolic --force "$definition/session" \
            "$services_dir/$name/session"
        fi
      fi
    done
  '';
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
  implementation =
    { contributions, dependencies, ... }:
    let
      inherit (dependencies) preferences login;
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
    in
    {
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
            session_start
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
          links = [
            {
              path = platform.paths.graphical_session_program;
              target = "${session_start}/bin/graphical-session-services";
            }
          ];
        })
      ];
    };
}
