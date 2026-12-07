{ cymenixos, ... }:
let
  inherit (builtins)
    baseNameOf
    elemAt
    filter
    fromJSON
    head
    match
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
    runit = "/runit";
    turnstile = "/turnstile";
    util-linux = "/util-linux";
    getent = "/getent";
    writeShellApplication = attributes: {
      inherit (attributes) name text;
      outPath = "/${attributes.name}";
    };
    writeText = _: text: text;
  };
  plan_file.executable = name: plan: "/plan/${name}/${toJSON plan}";
  runit_adapter = import ../. {
    cymenixos = cymenixos // {
      inherit plan_file;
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
  login_outcome =
    login: stated_contributions: stated_preferences:
    runit_adapter.implementation {
      node = { };
      contributions = stated_contributions;
      dependencies = {
        preferences = stated_preferences;
        inherit login;
        message_bus = null;
      };
    };
  implementation_outcome = login_outcome null;
  creating_outcome = login_outcome {
    runtime_directories = "creation";
  } [ ] preferences;
  creating_contributions = creating_outcome.contributions;
  creating_init = (elemAt creating_contributions 0).value;
  creating_stack = (elemAt creating_contributions 1).value;
  creating_hierarchy = (elemAt creating_contributions 2).value;
  contributions =
    stated_contributions:
    (implementation_outcome stated_contributions { }).contributions;
  receiver_key = contribution: contribution.receiver.key;
  init = (elemAt (contributions [ ]) 0).value;
  stack = (elemAt (contributions [ ]) 1).value;
  hierarchy =
    stated_contributions: (elemAt (contributions stated_contributions) 2).value;
  account_hierarchy =
    (elemAt (implementation_outcome [ ] preferences).contributions 2).value;
  stated_file =
    path: files:
    let
      stated_path = file: file.path == path;
    in
    (head (filter stated_path files)).source;
  configuration_file =
    path: stated_contributions:
    stated_file path (hierarchy stated_contributions).configuration_files;
  account_files = account_hierarchy.configuration_files;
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
  definition_plan =
    definition:
    let
      entry = listed_entry (farm_entries definition.path) "run";
    in
    fromJSON (head (match "/plan/run/(.*)" entry.path));
  run_plan = name: definition_plan (named_entry name);
  argument_text = argument: argument.text;
in
[
  {
    name = "turnstile contributes to the init, the stack and the hierarchy";
    outcome = map receiver_key (contributions [ ]);
    expectation = [
      "flavors.(flavor).startup.init"
      "flavors.(flavor).security.authentication.stack"
      "flavors.(flavor).base.hierarchy"
    ];
  }
  {
    name = "turnstile runs its daemon as the service turnstiled";
    outcome =
      let
        service = head init.services;
      in
      {
        inherit (service) name;
        inherit (service.invocation) program;
        path = service.invocation.environment.PATH;
      };
    expectation = {
      name = "turnstiled";
      program = "/turnstile/bin/turnstiled";
      path = "/runit/bin:/coreutils/bin:/pause/bin";
    };
  }
  {
    name =
      "turnstile joins every login session as the account services, whose"
      + " daemon opens its sessions through the service turnstiled";
    outcome = stack.participants;
    expectation = [
      {
        kind = "account_services";
        kinds.account_services.daemon_service = "turnstiled";
      }
    ];
  }
  {
    name =
      "turnstile places its files and the directory of its definitions in"
      + " the hierarchy";
    outcome = map (file: file.path) (hierarchy [ ]).configuration_files;
    expectation = [
      "/etc/turnstile/turnstiled.conf"
      "/etc/turnstile/backend/runit.conf"
      "/etc/account-services/machine"
    ];
  }
  {
    name = "turnstile creates the directory /run/turnstiled";
    outcome = (hierarchy [ ]).directories;
    expectation = [ { path = "/run/turnstiled"; } ];
  }
  {
    name =
      "turnstile installs itself, runit, its pause and the start of the"
      + " graphical session";
    outcome = map (program: program.name or program) (hierarchy [ ]).programs;
    expectation = [
      "/runit"
      "graphical-session-services"
      "/turnstile"
      "pause"
    ];
  }
  {
    name =
      "without a login, turnstile creates the runtime directories and exports"
      + " the bus address";
    outcome = configuration_file "/etc/turnstile/turnstiled.conf" [ ];
    expectation = ''
      backend = runit
      manage_rundir = yes
      rundir_path = /run/user/%u
      export_dbus_address = yes
      linger = no
    '';
  }
  {
    name =
      "beside a login that creates the runtime directories, every account has a"
      + " supervision of its services as a service of the init, and turnstile stays out";
    outcome = {
      receivers = map receiver_key creating_contributions;
      services = map (service: {
        inherit (service) name;
        program = baseNameOf service.invocation.program;
        arguments = map argument_text service.invocation.arguments;
      }) creating_init.services;
      programs = map (program: program.name or program) creating_hierarchy.programs;
      files = map (file: file.path) creating_hierarchy.configuration_files;
      inherit (creating_hierarchy) directories;
    };
    expectation = {
      receivers = [
        "flavors.(flavor).startup.init"
        "flavors.(flavor).security.authentication.stack"
        "flavors.(flavor).base.hierarchy"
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
      directories = [ ];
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
          contributions = [ ];
          dependencies = {
            preferences = { };
            login.runtime_directories = "creation";
            message_bus.activation = process.invocation "/bus/bin/activation" [ ];
          };
        };
        participant = head (elemAt bus_outcome.contributions 1).value.participants;
      in
      {
        inherit (participant) kind;
        file = participant.kinds.session_environment.file;
        bus_absence = creating_stack.participants;
      };
    expectation = {
      kind = "session_environment";
      file = ''
        DBUS_SESSION_BUS_ADDRESS DEFAULT="unix:path=''${XDG_RUNTIME_DIR}/bus"
      '';
      bus_absence = [ ];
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
        (presence session "trap end_services TERM INT")
        (presence session "while runtime_presence; do")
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
            inherit plan_file;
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
          contributions = received;
          dependencies = {
            preferences = { };
            login = null;
            message_bus = null;
          };
        };
        script_hierarchy = (elemAt script_outcome.contributions 2).value;
        script_definitions = farm_entries (
          stated_file "/etc/account-services/machine" script_hierarchy.configuration_files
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
    outcome = handoff_summary (run_plan "agent").handoff;
    expectation = home_summary login_service.invocation;
  }
  {
    name =
      "a service of the graphical session reads the environment of the"
      + " session through chpst in its own directory, then enters the home"
      + " of its account";
    outcome = {
      inherit ((run_plan "panel").handoff) program;
      arguments = map argument_text (run_plan "panel").handoff.arguments;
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
      "turnstile places the definitions of every user whose roles name"
      + " services below /etc/account-services/account, and none of a user whose"
      + " roles name none";
    outcome = map (file: file.path) account_files;
    expectation = [
      "/etc/turnstile/turnstiled.conf"
      "/etc/turnstile/backend/runit.conf"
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
    outcome = handoff_summary (definition_plan (account_entry "bob" "mpd")).handoff;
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
    outcome = map (file: file.path) (hierarchy [ ]).configuration_files;
    expectation = [
      "/etc/turnstile/turnstiled.conf"
      "/etc/turnstile/backend/runit.conf"
      "/etc/account-services/machine"
    ];
  }
  {
    name =
      "the backend builds the services of the session of an account through"
      + " account-services, after the profile of the account";
    outcome = configuration_file "/etc/turnstile/backend/runit.conf" [ ];
    expectation = ''
      services_dir="$XDG_RUNTIME_DIR/service"
      if [ -r "$HOME/.profile" ]; then
        . "$HOME/.profile"
      fi
      /coreutils/bin/mkdir --parents "$services_dir"
      XDG_RUNTIME_DIR="$XDG_RUNTIME_DIR" /account-services/bin/account-services
    '';
  }
  {
    name =
      "after the home of every user, a transition brings the running services"
      + " of its session to those of the new generation";
    outcome =
      let
        step_summary = step: {
          inherit (step) name predecessors;
          arguments = map argument_text step.invocation.arguments;
        };
      in
      map step_summary account_hierarchy.steps.transition;
    expectation =
      let
        step_summary = account_name: {
          name = "account_services_${account_name}";
          predecessors = [ "home_${account_name}" ];
          arguments = [
            "--reuid"
            account_name
            "--regid"
            account_name
            "--init-groups"
            "--reset-env"
            "/account-services/bin/account-services"
          ];
        };
      in
      map step_summary [
        "alice"
        "bob"
        "carol"
      ];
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
        "run:*) sv -w 10 force-restart \"$service\""
        "rm --recursive --force \"$service\""
      ];
    expectation = [
      true
      true
      true
    ];
  }
  {
    name = "turnstile starts no session bus of its own";
    outcome = map entry_name (
      farm_entries (configuration_file "/etc/account-services/machine" [ ])
    );
    expectation = [ ];
  }
  {
    name = "turnstile hands the start of the session services to the hierarchy";
    outcome = (hierarchy [ ]).graphical_session_programs;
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
          contributions = [ ];
          dependencies = {
            preferences = { };
            login = null;
            message_bus.activation = process.invocation "/bus/bin/activation" [ "--all" ];
          };
        };
        bus_hierarchy = (elemAt bus_outcome.contributions 2).value;
        session_program = elemAt bus_hierarchy.programs 1;
        activation_pattern =
          "bus_activation\\(\\) \\{\n"
          + "bus_socket=\"[$]XDG_RUNTIME_DIR/bus\"\nuntil \\[ -S \"[$]bus_socket\" ];.*"
          + "export DBUS_SESSION_BUS_ADDRESS=\"unix:path=[$]bus_socket\"\n"
          + "/plan/bus-activation/[^\n]*--all[^\n]*/bus/bin/activation[^\n]*\n.*";
      in
      match activation_pattern session_program.text != null;
    expectation = true;
  }
  {
    name = "the session services hand nothing to a bus the flavor lacks";
    outcome =
      let
        session_program = elemAt (hierarchy [ ]).programs 1;
      in
      match "bus_activation\\(\\) \\{\n:\n}\n.*services_directory=.*" session_program.text
      != null;
    expectation = true;
  }
  {
    name = "turnstile refuses a service of an account that depends on a port";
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
        + "account without dependencies, which turnstile cannot realize, found the "
        + "dependencies flavors.(flavor).services.message_bus"
      )
    ];
  }
  {
    name = "turnstile refuses a machine service of the accounts with a probe";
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
        + "once it runs, the one readiness turnstile realizes, found probe"
      )
    ];
  }
  {
    name = "turnstile refuses a service of an account that states a log";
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
        + "which turnstile cannot keep, found the log agent"
      )
    ];
  }
  {
    name = "turnstile realizes a service of an account that is ready once it runs";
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
]
