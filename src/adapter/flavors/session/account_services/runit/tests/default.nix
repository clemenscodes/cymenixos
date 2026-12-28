{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    baseNameOf
    concatMap
    elemAt
    filter
    fromJSON
    head
    match
    removeAttrs
    toJSON
    ;
  inherit (cymenixos)
    packages
    process
    ;
  stub_packages = {
    inherit (packages) lib;
    coreutils = "/coreutils";
    linkFarm = name: entries: "farm:${name}:${toJSON entries}";
    linux-pam = "/linux-pam";
    pam_rundir = "/pam_rundir";
    runit = "/runit";
    util-linux = "/util-linux";
    getent = "/getent";
    writeShellApplication = attributes: {
      inherit (attributes) name text;
      outPath = "/${attributes.name}";
    };
    writeText = _: text: text;
  };
  program_document =
    arguments:
    "/program/${arguments.name}/${toJSON (removeAttrs arguments [ "name" ])}";
  program_linux = cymenixos.linux // {
    invocation_program.executable = program_document;
  };
  runit_adapter = import ../. {
    cymenixos = cymenixos // {
      linux = program_linux;
      packages = stub_packages;
    };
  };
  service_filling =
    value:
    cymenixos.filling {
      type = cymenixos.services.structures.service;
      inherit value;
    };
  login_service = service_filling {
    name = "agent";
    invocation = process.invocation "/usr/bin/agent" [ "--quiet" ];
  };
  graphical_service = service_filling {
    name = "panel";
    invocation = process.invocation "/usr/bin/panel" [ "--bar" ];
  };
  received = [
    {
      services = {
        login = [ login_service ];
        graphical_session = [ graphical_service ];
      };
    }
  ];
  agent_service = service_filling {
    name = "gpg_agent";
    invocation = process.invocation "/gnupg/bin/gpg-agent" [ "--no-detach" ];
  };
  music_service = service_filling {
    name = "mpd";
    invocation = process.invocation "/mpd/bin/mpd" [ "--no-daemon" ];
  };
  idle_service = service_filling {
    name = "idle";
    invocation = process.invocation "/hypridle/bin/hypridle" [ ];
  };
  home_services = services: { session = { inherit services; }; };
  home_program = "/account-home-entry/bin/account-home-entry";
  handoff_summary = handoff: {
    inherit (handoff) program;
    arguments = map argument_text handoff.arguments;
  };
  home_summary = invocation: {
    program = home_program;
    arguments = [ invocation.program ] ++ map argument_text invocation.arguments;
  };
  preferences = {
    alice = [
      (home_services { login = [ agent_service ]; })
      (home_services { graphical_session = [ idle_service ]; })
    ];
    bob = [ (home_services { login = [ music_service ]; }) ];
    carol = [ { programs = [ "/kitty" ]; } ];
  };
  bus_session = {
    activation = process.invocation "/bus/bin/activation" [ "--all" ];
    socket = "session_socket";
    variables.SESSION_BUS = "address=\${XDG_RUNTIME_DIR}/session_socket";
    private_bus = process.invocation "/bus/bin/private-session-bus" [ ];
  };
  service_offer = value: {
    path = [ "provider" ];
    entry_names = { };
    inherit value;
  };
  home_offers =
    stated_preferences:
    let
      user_offers =
        user:
        map (value: {
          path = [ user ];
          entry_names = { inherit user; };
          inherit value;
        }) stated_preferences.${user};
    in
    concatMap user_offers (attrNames stated_preferences);
  creating_login = {
    path = [ "login" ];
    entry_names = { };
    value.runtime_directory_creation = true;
  };
  login_outcome =
    login_offers: service_values: stated_preferences:
    runit_adapter.implementation {
      node = { };
      dependencies = {
        message_bus = null;
        realizations = {
          account_services = map service_offer service_values;
          home = home_offers stated_preferences;
          login = login_offers;
        };
      };
    };
  implementation_outcome = login_outcome [ ];
  creating_outcome = login_outcome [ creating_login ] [ ] preferences;
  creating_realization = creating_outcome.interface.realization;
  creating_init = head creating_realization.services;
  creating_root = head creating_realization.root;
  realization =
    service_values:
    (implementation_outcome service_values { }).interface.realization;
  offered_channel = channel: creating_realization.${channel} != [ ];
  stack = head (realization [ ]).authentication;
  root_work = service_values: head (realization service_values).root;
  account_root =
    head
      (implementation_outcome [ ] preferences).interface.realization.root;
  stated_file =
    path: files:
    let
      stated_path = file: file.path == path;
    in
    (head (filter stated_path files)).source;
  configuration_file =
    path: service_values:
    stated_file path (root_work service_values).configuration_files;
  account_files = account_root.configuration_files;
  account_definitions =
    account_name:
    farm_entries (
      stated_file "/etc/account-services/account/${account_name}" account_files
    );
  account_entry = account_name: listed_entry (account_definitions account_name);
  farm_entries = farm: fromJSON (head (match "farm:[^:]*:(.*)" farm));
  entry_name = entry: entry.name;
  definitions = farm_entries (
    configuration_file "/etc/account-services/machine" received
  );
  listed_entry =
    entries: name:
    let
      name_presence = entry: entry.name == name;
    in
    head (filter name_presence entries);
  named_entry = listed_entry definitions;
  definition_names = map entry_name definitions;
  entry_names = entry: map entry_name (farm_entries entry.path);
  definition_program =
    definition:
    let
      entry = listed_entry (farm_entries definition.path) "run";
    in
    fromJSON (head (match "/program/run/(.*)" entry.path));
  named_program = name: definition_program (named_entry name);
  argument_text = argument: argument.text;
in
[
  {
    name = "runit offers the services, the authentication and the root of the interface linux";
    outcome = runit_adapter.realizations;
    expectation = [
      "services"
      "authentication"
      "root"
    ];
  }
  {
    name =
      "without a login that creates the runtime directories, every login session"
      + " receives its runtime directory from pam_rundir";
    outcome = stack.participants;
    expectation = [
      {
        kind = "runtime_directory";
        modules.pam.path = "/pam_rundir/lib/security/pam_rundir.so";
      }
    ];
  }
  {
    name = "runit writes the directory of the definitions of the machine in the root";
    outcome = map (file: file.path) (root_work [ ]).configuration_files;
    expectation = [ "/etc/account-services/machine" ];
  }
  {
    name = "runit installs itself and the start of the graphical session";
    outcome = map (program: program.name or program) (root_work [ ]).programs;
    expectation = [
      "/runit"
      "graphical-session-services"
    ];
  }
  {
    name =
      "every account has a supervision of its services as a service of the init,"
      + " and a login that creates the runtime directories needs no pam_rundir";
    outcome = {
      channels = filter offered_channel runit_adapter.realizations;
      services = map (service: {
        inherit (service) name;
        program = baseNameOf service.invocation.program;
        arguments = map argument_text service.invocation.arguments;
      }) creating_init.services;
      programs = map (program: program.name or program) creating_root.programs;
      files = map (file: file.path) creating_root.configuration_files;
    };
    expectation = {
      channels = [
        "services"
        "root"
      ];
      services =
        map
          (account_name: {
            name = "account_services_${account_name}";
            program = "account-supervision";
            arguments = [ account_name ];
          })
          [
            "alice"
            "bob"
            "carol"
          ];
      programs = [
        "/runit"
        "graphical-session-services"
      ];
      files = [
        "/etc/account-services/machine"
        "/etc/account-services/account/alice"
        "/etc/account-services/account/bob"
      ];
    };
  }
  {
    name =
      "beside a login that creates the runtime directories, every login session names"
      + " the session bus of its account once its runtime directory exists";
    outcome =
      let
        bus_outcome = runit_adapter.implementation {
          node = { };
          dependencies = {
            message_bus.session = bus_session;
            realizations = {
              home = [ ];
              login = [ creating_login ];
              account_services = [ ];
            };
          };
        };
        participant = head (head bus_outcome.interface.realization.authentication)
          .participants;
      in
      {
        inherit (participant) kind;
        inherit (participant.modules.pam) path arguments;
      };
    expectation = {
      kind = "session_environment";
      path = "/linux-pam/lib/security/pam_env.so";
      arguments = [
        ''
          conffile=SESSION_BUS DEFAULT="address=''${XDG_RUNTIME_DIR}/session_socket"
        ''
        "readenv=0"
      ];
    };
  }
  {
    name =
      "the supervision of an account waits for its runtime directory and ends its"
      + " services once the directory is gone or another one";
    outcome =
      let
        supervision = builtins.readFile ../account_supervision.sh;
        session = builtins.readFile ../account_session.sh;
        presence = script: text: packages.lib.hasInfix text script;
      in
      [
        (presence supervision "until runtime_ownership; do")
        (presence supervision "exec setpriv")
        (presence session "runsvdir -P \"$services_directory\" &")
        (presence session "trap 'exit 0' TERM INT")
        (presence session "while runtime_presence &&")
      ];
    expectation = [
      true
      true
      true
      true
      true
    ];
  }
  {
    name = "the definitions of an account are the services it receives";
    outcome = definition_names;
    expectation = [
      "agent"
      "panel"
    ];
  }
  {
    name =
      "a service of the login is a directory of the run program and the"
      + " finish program that delays its restart";
    outcome = entry_names (named_entry "agent");
    expectation = [
      "run"
      "finish"
    ];
  }
  {
    name = "a service of the graphical session has a marker of its session";
    outcome = entry_names (named_entry "panel");
    expectation = [
      "run"
      "finish"
      "session"
    ];
  }
  {
    name =
      "the finish program delays the restart of a service by five seconds"
      + " only after the service exited with an error, never after a signal"
      + " ended it";
    outcome =
      let
        script_adapter = import ../. {
          cymenixos = cymenixos // {
            linux = program_linux;
            packages = stub_packages // {
              writeShellApplication = attributes: {
                inherit (attributes) name text;
                outPath = "script:${attributes.text}";
              };
            };
          };
        };
        script_outcome = script_adapter.implementation {
          node = { };
          dependencies = {
            message_bus = null;
            realizations = {
              home = [ ];
              login = [ ];
              account_services = map service_offer received;
            };
          };
        };
        script_root = head script_outcome.interface.realization.root;
        script_definitions = farm_entries (
          stated_file "/etc/account-services/machine" script_root.configuration_files
        );
        script_service = listed_entry script_definitions "agent";
      in
      (listed_entry (farm_entries script_service.path) "finish").path;
    expectation =
      "script:"
      + ''
        exit_status="$1"
        if [ "$exit_status" -gt 0 ]; then
          sleep 5
        fi
      ''
      + "/bin/account-service-restart-delay";
  }
  {
    name = "a service of the login runs its own invocation in the home of its account";
    outcome = handoff_summary (named_program "agent").handoff;
    expectation = home_summary login_service.invocation;
  }
  {
    name =
      "a service of the graphical session reads the environment of the"
      + " session through chpst in its own directory, then enters the home"
      + " of its account";
    outcome = {
      inherit ((named_program "panel").handoff) program;
      arguments = map argument_text (named_program "panel").handoff.arguments;
    };
    expectation = {
      program = "/runit/bin/chpst";
      arguments = [
        "-e"
        "env"
        home_program
        "/usr/bin/panel"
        "--bar"
      ];
    };
  }
  {
    name =
      "runit writes the definitions of every user whose roles name"
      + " services below /etc/account-services/account, and none of a user whose"
      + " roles name none";
    outcome = map (file: file.path) account_files;
    expectation = [
      "/etc/account-services/machine"
      "/etc/account-services/account/alice"
      "/etc/account-services/account/bob"
    ];
  }
  {
    name =
      "the definitions of a user are exactly the services its roles name, in"
      + " the order of its roles";
    outcome = {
      alice = map entry_name (account_definitions "alice");
      bob = map entry_name (account_definitions "bob");
    };
    expectation = {
      alice = [
        "gpg_agent"
        "idle"
      ];
      bob = [ "mpd" ];
    };
  }
  {
    name = "the services of the roles of a user never reach the machine";
    outcome = map entry_name (
      farm_entries (stated_file "/etc/account-services/machine" account_files)
    );
    expectation = [ ];
  }
  {
    name = "a service of the login of a user runs its own invocation in the home of the user";
    outcome = handoff_summary (definition_program (account_entry "bob" "mpd"))
      .handoff;
    expectation = home_summary music_service.invocation;
  }
  {
    name = "a session service of a user has a marker of its session";
    outcome = entry_names (account_entry "alice" "idle");
    expectation = [
      "run"
      "finish"
      "session"
    ];
  }
  {
    name = "a flavor whose users name no services defines none for them";
    outcome = map (file: file.path) (root_work [ ]).configuration_files;
    expectation = [ "/etc/account-services/machine" ];
  }
  {
    name = "account-services adds, restarts and removes the services of a running session";
    outcome =
      let
        script = builtins.readFile ../account_services.sh;
        presence = text: packages.lib.hasInfix text script;
      in
      map presence [
        "mv \"$target\" \"$service\""
        "if ! sv -w 10 force-restart \"$service\"; then"
        "rm --recursive --force \"$service\""
      ];
    expectation = [
      true
      true
      true
    ];
  }
  {
    name = "runit starts no session bus of its own";
    outcome = map entry_name (
      farm_entries (configuration_file "/etc/account-services/machine" [ ])
    );
    expectation = [ ];
  }
  {
    name = "runit hands the start of the session services to the root";
    outcome = (root_work [ ]).graphical_session_programs;
    expectation = [
      "/graphical-session-services/bin/graphical-session-services"
    ];
  }
  {
    name = "the session services hand every variable to the bus first where the flavor has one";
    outcome =
      let
        bus_outcome = runit_adapter.implementation {
          node = { };
          dependencies = {
            message_bus.session = bus_session;
            realizations = {
              home = [ ];
              login = [ ];
              account_services = [ ];
            };
          };
        };
        bus_root = head bus_outcome.interface.realization.root;
        session_program = elemAt bus_root.programs 1;
        activation_pattern =
          "export_bus_variables\\(\\) \\{\n  :\n"
          + "  export SESSION_BUS='address='\"[$]XDG_RUNTIME_DIR\"/session_socket\n}\n"
          + "bus_socket=\"[$]XDG_RUNTIME_DIR\"/session_socket\n"
          + "bus_activation\\(\\) \\{\n  until \\[ -S \"[$]bus_socket\" ]; do\n"
          + "    sleep 0.05\n  done\n  export_bus_variables\n"
          + "  /program/bus-activation/[^\n]*--all[^\n]*/bus/bin/activation[^\n]*\n}\n.*";
      in
      match activation_pattern session_program.text != null;
    expectation = true;
  }
  {
    name = "the session services hand nothing to a bus the flavor lacks";
    outcome =
      let
        session_program = elemAt (root_work [ ]).programs 1;
      in
      match (
        "export_bus_variables\\(\\) \\{\n  :\n}\nbus_socket=\"\"\n"
        + "bus_activation\\(\\) \\{\n  :\n}\n.*services_directory=.*"
      ) session_program.text != null;
    expectation = true;
  }
  {
    name = "runit refuses a service of an account that depends on a port";
    outcome =
      map cymenixos.error.description
        (implementation_outcome [ ] {
          alice = [
            (home_services {
              login = [
                (
                  agent_service
                  // {
                    dependencies = [ cymenixos.tree.nodes."flavors/services/message_bus".port ];
                  }
                )
              ];
            })
          ];
        }).errors;
    expectation = [
      (
        "preferences.alice.services.gpg_agent.dependencies: expected a service of an "
        + "account without dependencies, which runit cannot realize, found the "
        + "dependencies flavors.(flavor).services.message_bus"
      )
    ];
  }
  {
    name = "runit refuses a service of an account that follows a port";
    outcome =
      map cymenixos.error.description
        (implementation_outcome [ ] {
          alice = [
            (home_services {
              login = [
                (
                  agent_service
                  // {
                    awaited_ports = [ cymenixos.tree.nodes."flavors/services/message_bus".port ];
                  }
                )
              ];
            })
          ];
        }).errors;
    expectation = [
      (
        "preferences.alice.services.gpg_agent.awaited_ports: expected a service of an "
        + "account without awaited ports, which runit cannot realize, found the "
        + "awaited ports flavors.(flavor).services.message_bus"
      )
    ];
  }
  {
    name = "runit refuses a machine service of the accounts with a probe";
    outcome =
      map cymenixos.error.description
        (implementation_outcome [
          {
            services = {
              login = [
                (
                  login_service
                  // {
                    readiness = {
                      variant = "probe";
                      probe = process.invocation "/bin/true" [ ];
                    };
                  }
                )
              ];
              graphical_session = [ ];
            };
          }
        ] { }).errors;
    expectation = [
      (
        "services.agent.readiness: expected a service of an account that is ready "
        + "once it runs, the one readiness runit realizes, found probe"
      )
    ];
  }
  {
    name = "runit refuses a service of an account that states a log";
    outcome =
      map cymenixos.error.description
        (implementation_outcome [
          {
            services = {
              login = [ (login_service // { log.name = "agent"; }) ];
              graphical_session = [ ];
            };
          }
        ] { }).errors;
    expectation = [
      (
        "services.agent.log: expected a service of an account without a log, "
        + "which runit cannot retain, found the log agent"
      )
    ];
  }
  {
    name = "a realization of the channel account_services reaches runit as a offer does";
    outcome =
      let
        logged_work.services = {
          login = [ (login_service // { log.name = "agent"; }) ];
          graphical_session = [ ];
        };
        offer_outcome = runit_adapter.implementation {
          node = { };
          dependencies = {
            message_bus = null;
            realizations = {
              home = [ ];
              login = [ ];
              account_services = [ { value = logged_work; } ];
            };
          };
        };
      in
      map cymenixos.error.description offer_outcome.errors;
    expectation = [
      (
        "services.agent.log: expected a service of an account without a log, "
        + "which runit cannot retain, found the log agent"
      )
    ];
  }
  {
    name = "runit realizes a service of an account that is ready once it runs";
    outcome = (implementation_outcome received preferences).errors;
    expectation = [ ];
  }
  {
    name =
      "the interface names the directory of the services of every user, "
      + "so the home of every user links its own";
    outcome =
      (implementation_outcome [ ] preferences).interface.service_directories;
    expectation = {
      alice = stated_file "/etc/account-services/account/alice" account_files;
      bob = stated_file "/etc/account-services/account/bob" account_files;
      carol = "farm:account-services-carol:[]";
    };
  }
  {
    name = "the graphical session supervises its services itself and ends them with its display";
    outcome =
      let
        session_script = builtins.readFile ../graphical_session_services.sh;
        services_script = builtins.readFile ../account_services.sh;
        presence = script: text: packages.lib.hasInfix text script;
      in
      [
        (presence session_script "runsvdir -P \"$services_directory\" &")
        (presence session_script "kill -HUP \"$supervisor\"")
        (presence services_script "session_dir=\"$XDG_RUNTIME_DIR/session_service\"")
      ];
    expectation = [
      true
      true
      true
    ];
  }
  {
    name =
      "every account synchronizes its running services in the phase completion,"
      + " which runs after every home is written";
    outcome = map (
      invocation: map argument_text invocation.arguments
    ) account_root.phases.completion;
    expectation =
      map
        (account_name: [
          "--reuid"
          account_name
          "--regid"
          account_name
          "--init-groups"
          "--reset-env"
          "/account-services/bin/account-services"
        ])
        [
          "alice"
          "bob"
          "carol"
        ];
  }
]
