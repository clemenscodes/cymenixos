{
  cymenixos,
  fixture,
}:
let
  inherit (cymenixos)
    filling
    packages
    type
    ;
  inherit (builtins)
    baseNameOf
    concatMap
    filter
    head
    match
    readFile
    replaceStrings
    ;
  inherit (packages)
    lib
    writeShellApplication
    writeText
    ;
  inherit (lib) drop getExe;
  card_pinentry =
    prompt:
    import ../card_pinentry {
      inherit packages;
      identifier_variables = [ ];
      display_prompt = getExe prompt;
    };
  inherit (fixture)
    entry_paths
    file_source
    program_names
    shell_languages
    ;
  agent_node = cymenixos.tree.nodes."flavors/applications/keys/agent";
  inherit (agent_node.adapters) gnupg;
  key = {
    file = "/keys/alice.asc";
    fingerprint = "ABCD1234";
  };
  agent_instance =
    {
      agent ? { },
      applications ? { },
      alice ? { },
      user ? "alice",
    }:
    fixture.instance {
      applications = applications // {
        keys.agent = {
          adapter = [ "gnupg" ];
        }
        // agent;
      };
      key = "keys.agent.adapters.gnupg";
      inherit alice user;
    };
  default_instance = agent_instance { };
  homes = default_instance.realization.home;
  home_values =
    path: role_instance:
    cymenixos.linux.field_values path role_instance.realization.home;
  service_name = service: service.name;
  service_names =
    role_instance:
    map service_name (home_values [ "session" "services" "login" ] role_instance);
  argument_text = argument: argument.text;
  invocation_options =
    invocation: drop 5 (map argument_text invocation.arguments);
  activation_options =
    role_instance:
    map invocation_options (home_values [ "activation" ] role_instance);
  first_arguments =
    role_instance:
    map argument_text (head (home_values [ "activation" ] role_instance)).arguments;
  private_presence = directory: directory.mode == "0700";
  private_paths =
    let
      directories = cymenixos.linux.field_values [ "directories" ] homes;
      private_directories = filter private_presence directories;
      directory_path = directory: directory.path;
    in
    map directory_path private_directories;
  trust_instance = agent_instance { agent.trusted_keys = [ key ]; };
  settings_errors =
    value:
    let
      stated_errors = type.errors {
        type = gnupg.settings;
        inherit value;
      };
      variant = stated_error: stated_error.variant;
    in
    map variant stated_errors;
  filled_settings = filling {
    type = gnupg.settings;
    value = { };
  };
  agent_source = file_source ".gnupg/gpg-agent.conf";
  agent_template = readFile ../foreign_code/gpg-agent.conf;
  agent_file =
    prompt:
    let
      agent_prompt = writeShellApplication {
        name = "agent-pinentry";
        text = ''
          export CARD_LOCAL_PINENTRY=${getExe prompt}
          exec ${getExe (card_pinentry prompt)}
        '';
      };
      prompt_program = getExe agent_prompt;
      agent_text = replaceStrings [ "@pinentry@" ] [ prompt_program ] agent_template;
    in
    "${writeText "gpg-agent.conf" agent_text}";
  prompt_line = match "(.*\n)?pinentry-program @pinentry@\n.*" agent_template;
  signing_pattern = "/nix/store/[a-z0-9]{32}-gnupg-[0-9.]+/bin/gpg2";
  encryption_pattern = "/nix/store/[a-z0-9]{32}-gnupg-[0-9.]+/bin/gpg";
  prompt_instance = agent_instance {
    agent.adapters.gnupg.passphrase.prompt = packages.pinentry-tty;
  };
  forwarded_instance = agent_instance {
    agent.forwardings.origins = [
      "amaru"
      "laptop"
    ];
  };
  implementation_outcome =
    {
      settings_value ? { },
      node_value ? { },
      smart_card ? null,
    }:
    gnupg.implementation {
      node = filling {
        type = gnupg.port.settings;
        value = node_value;
      };
      settings = filling {
        type = gnupg.settings;
        value = settings_value;
      };
      entries = {
        adapter = "gnupg";
        user = "alice";
      };
      dependencies = {
        inherit smart_card;
        realizations.elevation = [ ];
      };
    };
  implementation_files =
    path: arguments:
    file_source path (implementation_outcome arguments).interface.realization.home;
  card_file = arguments: implementation_files ".gnupg/scdaemon.conf" arguments;
  scdaemon_file = text: "${writeText "scdaemon.conf" text}";
  shared_card.access = "shared_daemon";
  shared_options = ''
    disable-ccid
  '';
  agent_prompt_source =
    arguments: implementation_files ".gnupg/gpg-agent.conf" arguments;
  forwarded_signing_pattern = "/nix/store/[a-z0-9]{32}-gpg-signature/bin/gpg-signature";
  directory_arguments =
    let
      services = home_values [ "session" "services" "login" ] forwarded_instance;
      directory_service = head (
        filter (service: service.name == "gpg_forwarded_directories") services
      );
      argument_text = argument: argument.text;
    in
    map argument_text directory_service.invocation.arguments;
  wrapper_hooks =
    package:
    filter (name: match ".*(make-.*wrapper-hook|wrap-.*hook).*" name != null) (
      map (input: input.name or "") (package.nativeBuildInputs or [ ])
    );
in
[
  {
    name = "a machine whose agent of the keys is gnupg assembles";
    outcome = map cymenixos.error.description default_instance.errors;
    expectation = [ ];
  }
  {
    name = "gnupg installs its program for its user";
    outcome = program_names homes;
    expectation = [ "gnupg" ];
  }
  {
    name = "gnupg writes the configuration of its agent and its card daemon";
    outcome = entry_paths "files" homes;
    expectation = [
      ".gnupg/gpg-agent.conf"
      ".gnupg/scdaemon.conf"
    ];
  }
  {
    name = "gnupg retains its directory private to its user";
    outcome = private_paths;
    expectation = [ ".gnupg" ];
  }
  {
    name = "the machine retains the directory of gnupg across starts";
    outcome = cymenixos.linux.field_values [ "persistence" "directories" ] homes;
    expectation = [ ".gnupg" ];
  }
  {
    name = "gnupg starts its agent with the first login of its user";
    outcome = service_names default_instance;
    expectation = [ "gpg_agent" ];
  }
  {
    name =
      "the agent of gnupg ends an agent a program started on its own and lives as"
      + " long as the program its supervisor retains, whoever moves its socket";
    outcome =
      let
        service = head (home_values [ "session" "services" "login" ] default_instance);
      in
      {
        program = baseNameOf service.invocation.program;
        inherit (service.invocation) arguments;
      };
    expectation = {
      program = "gpg-agent-start";
      arguments = [ ];
    };
  }
  {
    name = "once the graphical session runs, gnupg hands its agent the display and bus of it";
    outcome = map service_name (
      home_values [ "session" "services" "graphical_session" ] default_instance
    );
    expectation = [ "gpg_agent_session" ];
  }
  {
    name = "gnupg initializes zsh in the body of its initialization";
    outcome = concatMap (
      work: shell_languages work.initialization.body
    ) default_instance.realization.shell;
    expectation = [ "z_shell" ];
  }
  {
    name = "gnupg asks every shell to set GPG_TTY to its terminal, a shell it may lack";
    outcome = map (
      shells: shells.terminal_variables
    ) default_instance.realization.shells;
    expectation = [ [ "GPG_TTY" ] ];
  }
  {
    name = "gnupg hands the command of its machine its card pinentry as PINENTRY_PROGRAM";
    outcome = map (variable: {
      inherit (variable) name;
      program = baseNameOf variable.value;
    }) (head default_instance.realization.root).command.variables;
    expectation = [
      {
        name = "PINENTRY_PROGRAM";
        program = "card-pinentry";
      }
    ];
  }
  {
    name = "gnupg learns every arriving token and asks its PIN through its card pinentry";
    outcome =
      let
        token_work = head default_instance.realization.tokens;
      in
      {
        arrival = map baseNameOf token_work.arrival.programs;
        prompts = map baseNameOf token_work.passphrase.prompts;
      };
    expectation = {
      arrival = [ "gpg-card-learning" ];
      prompts = [ "card-pinentry" ];
    };
  }
  {
    name = "the card daemon of gnupg follows the smart card of the flavor by default";
    outcome = filled_settings.smart_card.options;
    expectation = null;
  }
  {
    name = "the card daemon of gnupg reaches the cards through a shared daemon of the flavor";
    outcome = card_file { smart_card = shared_card; };
    expectation = scdaemon_file shared_options;
  }
  {
    name = "the card daemon of gnupg reaches the cards on its own without a smart card";
    outcome = card_file { };
    expectation = scdaemon_file "";
  }
  {
    name = "the card daemon of gnupg reaches the cards on its own where the node declines them";
    outcome = card_file {
      smart_card = shared_card;
      node_value.smart_card = null;
    };
    expectation = scdaemon_file "";
  }
  {
    name = "stated options of the card daemon win over the smart card of the flavor";
    outcome = card_file {
      smart_card = shared_card;
      settings_value.smart_card.options = [ "disable-ccid" ];
    };
    expectation = scdaemon_file "disable-ccid\n";
  }
  {
    name = "a stated prompt of gnupg wins over pinentry-curses";
    outcome = agent_prompt_source {
      settings_value.passphrase.prompt = packages.pinentry-tty;
    };
    expectation = agent_file packages.pinentry-tty;
  }
  {
    name = "the prompt for the passphrase is a package, never its name";
    outcome = settings_errors { passphrase.prompt = "pinentry-curses"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name =
      "the agent asks the prompt for the passphrase through card-pinentry, "
      + "beside every forwarded agent";
    outcome = {
      sources = map agent_source [
        homes
        prompt_instance.realization.home
      ];
      prompt_presence = prompt_line != null;
    };
    expectation = {
      sources = map agent_file [
        packages.pinentry-curses
        packages.pinentry-tty
      ];
      prompt_presence = true;
    };
  }
  {
    name = "gnupg without a trusted key runs no invocation";
    outcome = activation_options default_instance;
    expectation = [ ];
  }
  {
    name = "a trusted key is imported, then the trust is imported and checked";
    outcome = map head (activation_options trust_instance);
    expectation = [
      "--import"
      "--import-ownertrust"
      "--yes"
    ];
  }
  {
    name = "every invocation of gnupg works in the directory of its user";
    outcome = {
      alice = first_arguments trust_instance;
      bob = first_arguments (agent_instance {
        agent.trusted_keys = [ key ];
        user = "bob";
      });
    };
    expectation = {
      alice = [
        "--homedir"
        "/home/alice/.gnupg"
        "--batch"
        "--quiet"
        "--no-autostart"
        "--import"
        "/keys/alice.asc"
      ];
      bob = [
        "--homedir"
        "/home/bob/.gnupg"
        "--batch"
        "--quiet"
        "--no-autostart"
        "--import"
        "/keys/alice.asc"
      ];
    };
  }
  {
    name = "a key alice trusts leaves bob with the keys of the flavor";
    outcome =
      let
        alice_trust = {
          alice.applications.keys.agent.trusted_keys = [ key ];
        };
      in
      {
        alice = map head (activation_options (agent_instance alice_trust));
        bob = activation_options (agent_instance (alice_trust // { user = "bob"; }));
      };
    expectation = {
      alice = [
        "--import"
        "--import-ownertrust"
        "--yes"
      ];
      bob = [ ];
    };
  }
  {
    name = "the interface of gnupg names gpg2 as the program that signs";
    outcome = match signing_pattern default_instance.interface.programs.signature;
    expectation = [ ];
  }
  {
    name = "the interface of gnupg names gpg as the program that encrypts";
    outcome = match encryption_pattern default_instance.interface.programs.encryption;
    expectation = [ ];
  }
  {
    name = "the interface of gnupg states its socket and the directory of forwarded agents";
    outcome = default_instance.interface.sockets;
    expectation = {
      local_path = "gnupg/S.gpg-agent";
      forwarding_directory = "gnupg-remote";
    };
  }
  {
    name = "gnupg prepares the directory of the agent of every origin at each login";
    outcome = {
      services = service_names forwarded_instance;
      arguments = directory_arguments;
    };
    expectation = {
      services = [
        "gpg_agent"
        "gpg_forwarded_directories"
      ];
      arguments = [
        "amaru"
        "laptop"
      ];
    };
  }
  {
    name = "gnupg with forwarded agents signs through the agent whose card is touched first";
    outcome = match forwarded_signing_pattern forwarded_instance.interface.programs.signature;
    expectation = [ ];
  }
  {
    name =
      "every signature of the race of the forwarded agents marks its request of a PIN as one of"
      + " the race, so the card pinentry of each agent asks its own machine alone";
    outcome = lib.hasInfix "export PINENTRY_USER_DATA=cymenixos-card-race\n" (
      readFile ../forwarded_signature.sh
    );
    expectation = true;
  }
  {
    name =
      "a signature of the race that ends with a wrong PIN starts anew, so its machine asks for"
      + " the PIN once more";
    outcome = lib.hasInfix (
      "failure_line=$(grep '^\\[GNUPG:\\] FAILURE sign ' \"$work_directory/$loser.err\" || true)\n"
      + "  failure_code=\${failure_line##* }\n"
      + "  if [ -n \"$failure_code\" ] && [ $((failure_code % 65536)) -eq 87 ]; then\n"
      + "    start_signer \"$loser\"\n"
    ) (readFile ../forwarded_signature.sh);
    expectation = true;
  }
  {
    name =
      "an agent forwarded after the race started joins it, since the race looks for new agents"
      + " every two seconds while it waits";
    outcome =
      let
        watch_pattern =
          ".*wait -n -p finished_process \"[$][{]signer_processes\\[@][}]\" "
          + "\"[$]watcher_process\".*join_agents silence.*";
      in
      match watch_pattern (readFile ../forwarded_signature.sh) != null;
    expectation = true;
  }
  {
    name = "gnupg offers the check of a machine the probe of its agent";
    outcome = map (stated_probe: {
      inherit (stated_probe) name expectation;
    }) (cymenixos.linux.field_values [ "probes" ] homes);
    expectation = [
      {
        name = "key_agent";
        expectation = "gpg-agent running for alice";
      }
    ];
  }
  {
    name = "gpg-agent runs under its own name, which nixpkgs wraps in no program";
    outcome = wrapper_hooks cymenixos.packages.gnupg;
    expectation = [ ];
  }
]
