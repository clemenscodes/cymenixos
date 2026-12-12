{ cymenixos, ... }:
let
  inherit (cymenixos)
    account_home
    adapter
    contribution
    packages
    ports
    process
    structure
    type
    ;
  inherit (builtins) readFile replaceStrings;
  inherit (packages)
    card_pinentry
    coreutils
    gnused
    gnupg
    lib
    pinentry-curses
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
    toLower
    ;
  inherit (structure) field;
  inherit (ports) preferences;
  inherit (ports.flavors.session) shell;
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
    stated_prompt: authentication:
    if stated_prompt != null then
      stated_prompt
    else if authentication != null then
      authentication.passphrase_prompt
    else
      pinentry-curses;
  private_directory = cymenixos.linux.private_directory ".gnupg";
  option_line = option: "${option}\n";
  trust_line = key: "${key.fingerprint}:6:\n";
  import_step_name = key: "gnupg_key_${toLower key.fingerprint}";
  ownertrust_step_name = "gnupg_ownertrust";
  agent_template = readFile ./foreign_code/gpg-agent.conf;
  prompt_placeholders = [ "@pinentry@" ];
  shell_initialization = readFile ./foreign_code/initialization.zsh;
in
adapter {
  port = ports.flavors.applications.keys.agent;
  name = "gnupg";
  receivers = [
    shell
    preferences
  ];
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
      prompt = passphrase_prompt settings.passphrase.prompt dependencies.authentication;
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
          exec ${getExe card_pinentry}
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
      import_step =
        key: process.step (import_step_name key) (import_invocation key) { };
      ownertrust_invocation = invocation [
        "--import-ownertrust"
        "${ownertrust}"
      ];
      ownertrust_predecessors.predecessors = map import_step_name trusted_keys;
      ownertrust_step =
        process.step ownertrust_step_name ownertrust_invocation
          ownertrust_predecessors;
      trust_database_invocation = invocation [
        "--yes"
        "--check-trustdb"
      ];
      trust_database_step =
        process.step "gnupg_trust_database" trust_database_invocation
          {
            predecessors = [ ownertrust_step_name ];
          };
      trust_steps = optionals (trusted_keys != [ ]) [
        ownertrust_step
        trust_database_step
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
            wait "$rest_process" || :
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
          while true; do
            display_name=""
            display_variable=""
            for socket_path in "$XDG_RUNTIME_DIR"/wayland-*; do
              socket_name="''${socket_path##*/}"
              case "$socket_name" in
              *.lock | *-*-*) continue ;;
              esac
              if [ -S "$socket_path" ]; then
                display_name="$socket_name"
                display_variable="WAYLAND_DISPLAY"
                break
              fi
            done
            if [ -z "$display_name" ]; then
              for socket_path in /tmp/.X11-unix/X*; do
                if [ -S "$socket_path" ]; then
                  display_name=":''${socket_path##*/X}"
                  display_variable="DISPLAY"
                  break
                fi
              done
            fi
            agent_reply=$(
              gpg-connect-agent --no-autostart "GETINFO pid" /bye < /dev/null 2>&1
            ) || true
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
        runtimeInputs = [
          package
          coreutils
        ];
        text = readFile ./card_learning.sh;
      };
      card_learning_service = {
        name = "gpg_card_learning";
        invocation = process.invocation (getExe card_learning) [ ];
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
          local = "gnupg/S.gpg-agent";
          forwarding_directory = "gnupg-remote";
        };
      };
      contributions = [
        (contribution shell {
          initialization.body.zsh = shell_initialization;
        })
        (contribution preferences {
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
            card_learning_service
          ]
          ++ optional forwarding_presence directory_service;
          session.services.graphical_session = [ session_binding_service ];
          activation.steps = map import_step trusted_keys ++ trust_steps;
          persistence.directories = [ ".gnupg" ];
        })
      ];
    };
}
