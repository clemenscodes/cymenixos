{ cymenixos, platform }:
let
  inherit (cymenixos)
    contribution
    filling
    packages
    type
    ;
  inherit (builtins)
    attrNames
    baseNameOf
    filter
    head
    match
    readFile
    replaceStrings
    ;
  inherit (packages)
    card_pinentry
    lib
    writeShellApplication
    writeText
    ;
  inherit (lib) getExe;
  fixture = import ../../../../../tests/fixture { inherit cymenixos platform; };
  inherit (fixture)
    entry_paths
    file_source
    implementation_values
    program_names
    shell_work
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
          adapter = "gnupg";
        }
        // agent;
      };
      key = "keys.agent";
      inherit alice user;
    };
  default_instance = agent_instance { };
  inherit (default_instance) contributions;
  home_values =
    path: role_instance: contribution.values path role_instance.contributions;
  service_name = service: service.name;
  service_names =
    role_instance:
    map service_name (home_values [ "session" "services" "login" ] role_instance);
  step_summary = step: { inherit (step) name predecessors; };
  step_name = step: step.name;
  step_summaries =
    role_instance:
    map step_summary (home_values [ "activation" "steps" ] role_instance);
  first_arguments =
    role_instance:
    let
      step = head (home_values [ "activation" "steps" ] role_instance);
      argument_text = argument: argument.text;
    in
    map argument_text step.invocation.arguments;
  private_presence = directory: directory.mode == "0700";
  private_paths =
    let
      directories = contribution.values [ "directories" ] contributions;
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
          exec ${getExe card_pinentry}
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
      authentication ? null,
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
      dependencies = { inherit smart_card authentication; };
    };
  implementation_files =
    path: arguments:
    file_source path (implementation_values (implementation_outcome arguments));
  card_file = arguments: implementation_files ".gnupg/scdaemon.conf" arguments;
  scdaemon_file = text: "${writeText "scdaemon.conf" text}";
  shared_card.access = "shared_daemon";
  shared_options = ''
    disable-ccid
    pcsc-shared
  '';
  agent_prompt_source =
    arguments: implementation_files ".gnupg/gpg-agent.conf" arguments;
  session_prompt = packages.pinentry-qt;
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
in
[
  {
    name = "a machine whose agent of the keys is gnupg assembles";
    outcome = map cymenixos.error.description default_instance.errors;
    expectation = [ ];
  }
  {
    name = "gnupg installs its program for its user";
    outcome = program_names contributions;
    expectation = [ "gnupg" ];
  }
  {
    name = "gnupg places the configuration of its agent and its card daemon";
    outcome = entry_paths "files" contributions;
    expectation = [
      ".gnupg/gpg-agent.conf"
      ".gnupg/scdaemon.conf"
    ];
  }
  {
    name = "gnupg keeps its directory private to its user";
    outcome = private_paths;
    expectation = [ ".gnupg" ];
  }
  {
    name = "the machine keeps the directory of gnupg across starts";
    outcome = contribution.values [ "persistence" "directories" ] contributions;
    expectation = [ ".gnupg" ];
  }
  {
    name = "gnupg starts its agent and the learning of its cards with the first login of its user";
    outcome = service_names default_instance;
    expectation = [
      "gpg_agent"
      "gpg_card_learning"
    ];
  }
  {
    name =
      "the agent of gnupg ends an agent a program started on its own and lives as"
      + " long as the program its supervisor keeps, whoever moves its socket";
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
    outcome = attrNames (shell_work contributions).initialization.body;
    expectation = [ "zsh" ];
  }
  {
    name = "the card daemon of gnupg follows the smart card of the flavor by default";
    outcome = filled_settings.smart_card.options;
    expectation = null;
  }
  {
    name = "the card daemon of gnupg shares the cards of a shared daemon of the flavor";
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
      node_value.smart_card.presence = "absence";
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
    name = "gnupg requests the passphrase through the prompt of the authentication agent";
    outcome = agent_prompt_source {
      authentication.passphrase_prompt = session_prompt;
    };
    expectation = agent_file session_prompt;
  }
  {
    name = "a stated prompt of gnupg wins over the prompt of the authentication agent";
    outcome = agent_prompt_source {
      authentication.passphrase_prompt = session_prompt;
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
        contributions
        prompt_instance.contributions
      ];
      presence = prompt_line != null;
    };
    expectation = {
      sources = map agent_file [
        packages.pinentry-curses
        packages.pinentry-tty
      ];
      presence = true;
    };
  }
  {
    name = "gnupg without a trusted key runs no step";
    outcome = step_summaries default_instance;
    expectation = [ ];
  }
  {
    name = "a trusted key is imported, then the trust is imported and checked";
    outcome = step_summaries trust_instance;
    expectation = [
      {
        name = "gnupg_key_abcd1234";
        predecessors = [ ];
      }
      {
        name = "gnupg_ownertrust";
        predecessors = [ "gnupg_key_abcd1234" ];
      }
      {
        name = "gnupg_trust_database";
        predecessors = [ "gnupg_ownertrust" ];
      }
    ];
  }
  {
    name = "every step of gnupg works in the directory of its user";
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
        alice = map step_name (
          home_values [ "activation" "steps" ] (agent_instance alice_trust)
        );
        bob = step_summaries (agent_instance (alice_trust // { user = "bob"; }));
      };
    expectation = {
      alice = [
        "gnupg_key_abcd1234"
        "gnupg_ownertrust"
        "gnupg_trust_database"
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
      local = "gnupg/S.gpg-agent";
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
        "gpg_card_learning"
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
]
