{ core, platform }:
let
  inherit (builtins)
    elemAt
    filter
    fromJSON
    head
    isString
    match
    split
    toJSON
    ;
  inherit (core) process;
  packages = {
    coreutils = "/coreutils";
    linkFarm = name: entries: "farm:${name}:${toJSON entries}";
    runit = "/runit";
    turnstile = "/turnstile";
    writeShellApplication = attributes: {
      inherit (attributes) name;
      outPath = "/${attributes.name}";
    };
    writeText = _: text: text;
  };
  plan_file.executable = name: plan: "/plan/${name}/${toJSON plan}";
  turnstile = import ../. {
    inherit
      core
      packages
      plan_file
      platform
      ;
    inherit (platform.tree) ports;
  };
  login_service = {
    name = "agent";
    invocation = process.invocation "/usr/bin/agent" [ "--quiet" ];
  };
  graphical_service = {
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
  agent_service = {
    name = "gpg_agent";
    invocation = process.invocation "/gnupg/bin/gpg-agent" [ "--no-detach" ];
  };
  music_service = {
    name = "mpd";
    invocation = process.invocation "/mpd/bin/mpd" [ "--no-daemon" ];
  };
  idle_service = {
    name = "idle";
    invocation = process.invocation "/hypridle/bin/hypridle" [ ];
  };
  home_services = services: { session = { inherit services; }; };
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
    turnstile.implementation {
      node = { };
      contributions = stated_contributions;
      dependencies = {
        preferences = stated_preferences;
        inherit login;
      };
    };
  implementation_outcome = login_outcome null;
  managed_configuration =
    login:
    let
      files = (elemAt (login_outcome login [ ] { }).contributions 2).value;
    in
    stated_file "/etc/turnstile/turnstiled.conf" files.configuration_files;
  management_presence =
    line: isString line && match "manage_rundir = .*" line != null;
  management_line =
    login:
    head (filter management_presence (split "\n" (managed_configuration login)));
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
      stated_file "/etc/turnstile/account/${account_name}" account_files
    );
  account_entry = account_name: listed_entry (account_definitions account_name);
  farm_entries = farm: fromJSON (head (match "farm:[^:]*:(.*)" farm));
  entry_name = entry: entry.name;
  definitions = farm_entries (
    configuration_file "/etc/turnstile/service" received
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
  pause_plan = toJSON {
    handoff = process.invocation "/coreutils/bin/sleep" [ "infinity" ];
  };
  pause_entries = toJSON [
    {
      name = "bin/pause";
      path = "/plan/pause/${pause_plan}";
    }
  ];
  pause_farm = "farm:turnstile-pause:${pause_entries}";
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
      path = "/runit/bin:/coreutils/bin:${pause_farm}/bin";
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
      "/etc/turnstile/service"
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
      "/turnstile"
      "/runit"
      pause_farm
      "graphical-session-services"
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
    name = "a login that creates the runtime directories keeps them to itself";
    outcome = map management_line [
      { runtime_directories = "creation"; }
      { runtime_directories = "omission"; }
    ];
    expectation = [
      "manage_rundir = no"
      "manage_rundir = yes"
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
    name = "a service of the login is a directory of the run program alone";
    outcome = entry_names (named_entry "agent");
    expectation = [ "run" ];
  }
  {
    name = "a service of the graphical session has a marker of its session";
    outcome = entry_names (named_entry "panel");
    expectation = [
      "run"
      "session"
    ];
  }
  {
    name = "a service of the login runs its own invocation";
    outcome = (run_plan "agent").handoff;
    expectation = fromJSON (toJSON login_service.invocation);
  }
  {
    name =
      "a service of the graphical session runs through chpst with the"
      + " environment of the session";
    outcome = {
      inherit ((run_plan "panel").handoff) program;
      arguments = map argument_text (run_plan "panel").handoff.arguments;
    };
    expectation = {
      program = "/runit/bin/chpst";
      arguments = [
        "-e"
        "env"
        "/usr/bin/panel"
        "--bar"
      ];
    };
  }
  {
    name =
      "turnstile places the definitions of every user whose roles name"
      + " services below /etc/turnstile/account, and none of a user whose"
      + " roles name none";
    outcome = map (file: file.path) account_files;
    expectation = [
      "/etc/turnstile/turnstiled.conf"
      "/etc/turnstile/backend/runit.conf"
      "/etc/turnstile/service"
      "/etc/turnstile/account/alice"
      "/etc/turnstile/account/bob"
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
      farm_entries (stated_file "/etc/turnstile/service" account_files)
    );
    expectation = [ ];
  }
  {
    name = "a service of the login of a user runs its own invocation";
    outcome = (definition_plan (account_entry "bob" "mpd")).handoff;
    expectation = fromJSON (toJSON music_service.invocation);
  }
  {
    name = "a session service of a user has a marker of its session";
    outcome = entry_names (account_entry "alice" "idle");
    expectation = [
      "run"
      "session"
    ];
  }
  {
    name = "a flavor whose users name no services defines none for them";
    outcome = map (file: file.path) (hierarchy [ ]).configuration_files;
    expectation = [
      "/etc/turnstile/turnstiled.conf"
      "/etc/turnstile/backend/runit.conf"
      "/etc/turnstile/service"
    ];
  }
  {
    name =
      "the backend links the services of the machine, of the account of its"
      + " user and of its home, so a later one of the same name wins";
    outcome = configuration_file "/etc/turnstile/backend/runit.conf" [ ];
    expectation = ''
      services_dir="$XDG_RUNTIME_DIR/service"
      if [ -r "$HOME/.profile" ]; then
        . "$HOME/.profile"
      fi
      /coreutils/bin/mkdir --parents "$services_dir"
      for definition in /etc/turnstile/service/* \
        /etc/turnstile/account/"$USER"/* \
        "$HOME"/.config/service/*; do
        if [ -e "$definition/run" ]; then
          name=$(/coreutils/bin/basename "$definition")
          /coreutils/bin/mkdir --parents "$services_dir/$name" \
            "$XDG_RUNTIME_DIR/supervise.$name"
          /coreutils/bin/ln --symbolic --force "$definition/run" \
            "$services_dir/$name/run"
          /coreutils/bin/ln --symbolic --force --no-dereference \
            "$XDG_RUNTIME_DIR/supervise.$name" "$services_dir/$name/supervise"
          if [ -e "$definition/session" ]; then
            /coreutils/bin/touch "$services_dir/$name/down"
            /coreutils/bin/ln --symbolic --force "$definition/session" \
              "$services_dir/$name/session"
          fi
        fi
      done
    '';
  }
  {
    name = "turnstile starts no session bus of its own";
    outcome = map entry_name (
      farm_entries (configuration_file "/etc/turnstile/service" [ ])
    );
    expectation = [ ];
  }
  {
    name = "turnstile places the start of the session services at the path of the platform";
    outcome = (hierarchy [ ]).links;
    expectation = [
      {
        path = platform.paths.graphical_session_program;
        target = "/graphical-session-services/bin/graphical-session-services";
      }
    ];
  }
]
