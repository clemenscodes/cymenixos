{ cymenixos, ... }:
let
  inherit (cymenixos.linux.structures) channels;
  inherit (cymenixos)
    account_home
    adapter
    packages
    ports
    process
    structure
    type
    ;
  inherit (builtins) readFile replaceStrings;
  inherit (packages)
    coreutils
    gnugrep
    gnused
    gnupg
    lib
    pinentry-curses
    procps
    writeShellApplication
    writeText
    ;
  inherit (lib)
    concatMapStrings
    concatMapStringsSep
    escapeShellArg
    getExe
    optional
    optionals
    ;
  inherit (structure) field;
  passphrase = structure "gnupg passphrase" {
    prompt = field (type.option type.derivation) { default = null; };
  };
  smart_card = structure "gnupg smart card" {
    options = field (type.option (type.list type.text)) { default = null; };
  };
  shared_daemon_options = [
    "disable-ccid"
    "pcsc-shared"
  ];
  card_options =
    card:
    if card != null && card.access == "shared_daemon" then
      shared_daemon_options
    else
      [ ];
  passphrase_prompt =
    stated_prompt: if stated_prompt != null then stated_prompt else pinentry-curses;
  private_directory = cymenixos.linux.private_directory ".gnupg";
  option_line = option: "${option}\n";
  trust_line = key: "${key.fingerprint}:6:\n";
  agent_template = readFile ./foreign_code/gpg-agent.conf;
  prompt_placeholders = [ "@pinentry@" ];
  shell_initialization = readFile ./foreign_code/initialization.zsh;
  identifier_variable = offer: offer.value.identifier_variable;
  card_pinentry =
    offers: display_prompt:
    import ./card_pinentry {
      inherit packages;
      identifier_variables = map identifier_variable offers;
      inherit display_prompt;
    };
  agent_probe =
    account:
    let
      program = writeShellApplication {
        name = "gpg-agent-probe";
        runtimeInputs = [ procps ];
        text = ''
          pgrep --quiet --uid ${escapeShellArg account} --exact gpg-agent
        '';
      };
    in
    {
      name = "key_agent";
      invocation = process.invocation "${program}/bin/gpg-agent-probe" [ ];
      expectation = "gpg-agent running for ${account}";
    };
in
adapter {
  port = ports.flavors.applications.keys.agent;
  name = "gnupg";
  realizations = [
    "home"
    "shell"
    "root"
    "shells"
    "tokens"
  ];
  required_realizations = [ "root" ];
  kernel_interfaces = [ "linux" ];
  dependencies.realizations.elevation = type.realizations "elevation" channels.elevation;
  settings = structure "gnupg" {
    package = field type.derivation { default = gnupg; };
    passphrase = field passphrase { default = { }; };
    smart_card = field smart_card { default = { }; };
  };
  implementation =
    {
      node,
      settings,
      entries,
      dependencies,
      ...
    }:
    let
      inherit (node) trusted_keys;
      card_program = card_pinentry dependencies.realizations.elevation local_prompt_program;
      card_prompt = getExe card_program;
      card_concern = cymenixos.concern {
        port = ports.flavors.security.tokens.smart_card;
        interface = dependencies.smart_card;
        exception = node.smart_card;
        path = [ "smart_card" ];
      };
      stated_options = settings.smart_card.options;
      scdaemon_options =
        if stated_options == null then
          card_options card_concern.value
        else
          stated_options;
      prompt = passphrase_prompt settings.passphrase.prompt;
      inherit (settings) package;
      home = account_home entries.user;
      program = "${package}/bin/gpg";
      batch_arguments = [
        "--homedir"
        "${home}/${private_directory.path}"
        "--batch"
        "--quiet"
        "--no-autostart"
      ];
      invocation =
        options:
        let
          arguments = batch_arguments ++ options;
        in
        process.invocation program arguments;
      local_prompt_program = getExe prompt;
      agent_prompt = writeShellApplication {
        name = "agent-pinentry";
        text = ''
          export CARD_LOCAL_PINENTRY=${local_prompt_program}
          exec ${card_prompt}
        '';
      };
      prompt_programs = [ (getExe agent_prompt) ];
      agent_text = replaceStrings prompt_placeholders prompt_programs agent_template;
      agent_configuration = writeText "gpg-agent.conf" agent_text;
      card_text = concatMapStrings option_line scdaemon_options;
      card_configuration = writeText "scdaemon.conf" card_text;
      ownertrust_text = concatMapStrings trust_line trusted_keys;
      ownertrust = writeText "ownertrust" ownertrust_text;
      import_invocation =
        key:
        invocation [
          "--import"
          key.file
        ];
      ownertrust_invocation = invocation [
        "--import-ownertrust"
        "${ownertrust}"
      ];
      trust_database_invocation = invocation [
        "--yes"
        "--check-trustdb"
      ];
      trust_invocations = optionals (trusted_keys != [ ]) [
        ownertrust_invocation
        trust_database_invocation
      ];
      agent_anchor = writeShellApplication {
        name = "gpg-agent-anchor";
        runtimeInputs = [
          package
          coreutils
        ];
        text = ''
          rest_process=""
          agent_end() {
            gpgconf --kill gpg-agent
            if [ -n "$rest_process" ]; then
              kill "$rest_process"
            fi
            exit 0
          }
          trap agent_end TERM INT
          while true; do
            sleep infinity &
            rest_process=$!
            rest_status=0
            wait "$rest_process" || rest_status=$?
            if [ "$rest_status" -lt 128 ]; then
              echo "error: gpg-agent-anchor: rest ended with status $rest_status" >&2
            fi
          done
        '';
      };
      agent_start = writeShellApplication {
        name = "gpg-agent-start";
        runtimeInputs = [
          package
          coreutils
        ];
        text = ''
          agent_presence() {
            agent_reply=$(gpg-connect-agent --no-autostart "GETINFO pid" /bye < /dev/null 2>&1)
            case "$agent_reply" in
              *"D "*) return 0 ;;
            esac
            return 1
          }
          gpgconf --kill gpg-agent
          while agent_presence; do
            sleep 0.1
          done
          exec gpg-agent --daemon --no-detach --disable-check-own-socket -- \
            ${agent_anchor}/bin/gpg-agent-anchor
        '';
      };
      agent_invocation = process.invocation "${agent_start}/bin/gpg-agent-start" [ ];
      session_binding = writeShellApplication {
        name = "gpg-agent-session";
        runtimeInputs = [
          package
          coreutils
          gnused
        ];
        text = ''
          unset GPG_TTY
          bound_state=""
          display_variable=WAYLAND_DISPLAY
          if [ -z "''${WAYLAND_DISPLAY-}" ]; then
            display_variable=DISPLAY
          fi
          display_name="''${!display_variable-}"
          reported_status=0
          while true; do
            agent_status=0
            agent_reply=$(
              gpg-connect-agent --no-autostart "GETINFO pid" /bye < /dev/null 2>&1
            ) || agent_status=$?
            if [ "$agent_status" != 0 ] && [ "$agent_status" != "$reported_status" ]; then
              echo "gpg-agent-session: agent unreachable, status $agent_status: $agent_reply" >&2
            fi
            reported_status=$agent_status
            agent_pid=$(sed -n 's/^D //p' <<< "$agent_reply")
            current_state="$display_name $agent_pid"
            binding_presence=yes
            if [ -z "$display_name" ] || [ -z "$agent_pid" ]; then
              binding_presence=""
            elif [ "$current_state" = "$bound_state" ]; then
              binding_presence=""
            fi
            if [ -n "$binding_presence" ]; then
              if env "$display_variable=$display_name" \
                gpg-connect-agent --no-autostart updatestartuptty /bye < /dev/null > /dev/null; then
                bound_state="$current_state"
              fi
            fi
            sleep 2
          done
        '';
      };
      session_binding_invocation =
        process.invocation "${session_binding}/bin/gpg-agent-session"
          [ ];
      session_binding_service = {
        name = "gpg_agent_session";
        invocation = session_binding_invocation;
      };
      card_learning = writeShellApplication {
        name = "gpg-card-learning";
        runtimeInputs = [ package ];
        text = readFile ./card_learning.sh;
      };
      forwarded_agents = node.forwardings.origins;
      forwarding_presence = forwarded_agents != [ ];
      shell_array =
        name: words: "${name}=(${concatMapStringsSep " " escapeShellArg words})\n";
      key_files = map (key: key.file) trusted_keys;
      forwarded_signature = writeShellApplication {
        name = "gpg-signature";
        runtimeInputs = [
          package
          coreutils
          gnugrep
        ];
        text =
          shell_array "key_files" key_files
          + shell_array "agent_names" forwarded_agents
          + readFile ./forwarded_signature.sh;
      };
      forwarded_directories = writeShellApplication {
        name = "gpg-forwarded-directories";
        runtimeInputs = [
          package
          coreutils
        ];
        text = readFile ./forwarded_directories.sh;
      };
      directory_program = getExe forwarded_directories;
      directory_invocation = process.invocation directory_program forwarded_agents;
      directory_service = {
        name = "gpg_forwarded_directories";
        invocation = directory_invocation;
      };
      signing_program =
        if forwarding_presence then
          "${forwarded_signature}/bin/gpg-signature"
        else
          "${package}/bin/gpg2";
    in
    {
      inherit (card_concern) errors;
      interface = {
        programs = {
          signature = signing_program;
          encryption = program;
        };
        sockets = {
          local_path = "gnupg/S.gpg-agent";
          forwarding_directory = "gnupg-remote";
        };
        default_selection = node.default_agent == entries.adapter;
      };
      interface.realization = {
        home = [
          {
            programs = [ package ];
            directories = [ private_directory ];
            files = [
              {
                path = ".gnupg/gpg-agent.conf";
                source = "${agent_configuration}";
              }
              {
                path = ".gnupg/scdaemon.conf";
                source = "${card_configuration}";
              }
            ];
            session.services.login = [
              {
                name = "gpg_agent";
                invocation = agent_invocation;
              }
            ]
            ++ optional forwarding_presence directory_service;
            session.services.graphical_session = [ session_binding_service ];
            activation = map import_invocation trusted_keys ++ trust_invocations;
            persistence.directories = [ ".gnupg" ];
            probes = [ (agent_probe entries.user) ];
          }
        ];
        shell = [
          {
            initialization.body.z_shell = shell_initialization;
          }
        ];
        root = [
          {
            command.variables = [
              {
                name = "PINENTRY_PROGRAM";
                value = card_prompt;
              }
            ];
          }
        ];
        shells = [
          {
            terminal_variables = [ "GPG_TTY" ];
          }
        ];
        tokens = [
          {
            arrival.programs = [ (getExe card_learning) ];
            passphrase.prompts = [ card_prompt ];
          }
        ];
      };
    };
}
