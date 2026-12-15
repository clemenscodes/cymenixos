{ packages, identifier_variables }:
let
  inherit (packages)
    coreutils
    gnugrep
    gnupg
    lib
    writeShellApplication
    ;
  inherit (lib) foldr;
  identifier_fallback =
    variable: fallback: "\${" + variable + ":-" + fallback + "}";
  identifier_expression =
    foldr identifier_fallback "$(id -u)"
      identifier_variables;
in
writeShellApplication {
  name = "card-pinentry";
  runtimeInputs = [
    coreutils
    gnugrep
    gnupg
  ];
  text = ''
    account_identifier="${identifier_expression}"
    caller_pid="$PPID"
    reply_directory=$(mktemp --directory)
    agent_pids=()
    watcher_pid=""
    stop_process() {
      stopped_pid="$1"
      if ! stop_text=$(kill "$stopped_pid" 2>&1); then
        if [ -d "/proc/$stopped_pid" ]; then
          echo "card-pinentry: process $stopped_pid refused its stop: $stop_text" >&2
        fi
      fi
    }
    release() {
      for agent_pid in "''${agent_pids[@]}"; do
        stop_process "$agent_pid"
      done
      agent_pids=()
      if [ -n "$watcher_pid" ]; then
        stop_process "$watcher_pid"
      fi
      watcher_pid=""
    }
    leave() {
      release
      rm --recursive --force "$reply_directory"
    }
    trap leave EXIT
    trap 'exit 1' TERM INT HUP
    watch_caller() {
      while [ -d "/proc/$caller_pid" ]; do
        sleep 1
      done
      kill -TERM "$$"
    }
    description="PIN+of+the+card"
    prompt="PIN"
    local_description="PIN of the card"
    local_prompt="PIN"
    local_options=()
    race_cache=cymenixos-card-race
    race_request=""
    card_pin() {
      release
      declare -A reply_files=()
      declare -A process_agent_sockets=()
      reply_index=0
      remote_sockets=()
      for remote_socket in "/run/user/$account_identifier"/gnupg-remote/*/S.gpg-agent; do
        if [ -S "$remote_socket" ]; then
          remote_sockets+=("$remote_socket")
        fi
      done
      agent_sockets=()
      if [ -z "''${CARD_LOCAL_PINENTRY-}" ]; then
        agent_sockets=("/run/user/$account_identifier/gnupg/S.gpg-agent")
      fi
      if [ -z "$race_request" ]; then
        agent_sockets+=("''${remote_sockets[@]}")
        if [ -n "''${CARD_AGENT_SOCKET-}" ]; then
          place_presence=""
          for agent_socket in "''${agent_sockets[@]}"; do
            if [ "$agent_socket" -ef "$CARD_AGENT_SOCKET" ]; then
              place_presence=yes
            fi
          done
          if [ -z "$place_presence" ]; then
            agent_sockets+=("$CARD_AGENT_SOCKET")
          fi
        fi
      fi
      if [ -n "''${CARD_LOCAL_PINENTRY-}" ]; then
        reply_index=$((reply_index + 1))
        reply_file="$reply_directory/reply.$reply_index"
        {
          for local_option in "''${local_options[@]}"; do
            echo "$local_option"
          done
          echo "SETDESC $local_description"
          echo "SETPROMPT $local_prompt"
          echo GETPIN
          echo BYE
        } | "$CARD_LOCAL_PINENTRY" > "$reply_file" &
        agent_pids+=("$!")
        reply_files[$!]="$reply_file"
        process_agent_sockets[$!]="the pinentry of this machine"
      fi
      for agent_socket in "''${agent_sockets[@]}"; do
        if [ -S "$agent_socket" ]; then
          reply_index=$((reply_index + 1))
          reply_file="$reply_directory/reply.$reply_index"
          gpg-connect-agent --no-autostart --raw-socket "$agent_socket" \
            "CLEAR_PASSPHRASE $race_cache" \
            "GET_PASSPHRASE --data $race_cache X $prompt $description" /bye \
            < /dev/null > "$reply_file" &
          agent_pids+=("$!")
          reply_files[$!]="$reply_file"
          process_agent_sockets[$!]="$agent_socket"
        else
          echo "card-pinentry: no agent at $agent_socket" >&2
        fi
      done
      watch_caller &
      watcher_pid="$!"
      pin_line=""
      while [ "''${#agent_pids[@]}" -gt 0 ] && [ -z "$pin_line" ]; do
        finished_pid=""
        agent_status=0
        if ! wait -n -p finished_pid "''${agent_pids[@]}"; then
          agent_status=1
        fi
        if [ -z "$finished_pid" ]; then
          break
        fi
        remaining_pids=()
        for agent_pid in "''${agent_pids[@]}"; do
          if [ "$agent_pid" != "$finished_pid" ]; then
            remaining_pids+=("$agent_pid")
          fi
        done
        agent_pids=("''${remaining_pids[@]}")
        reply_file="''${reply_files[$finished_pid]}"
        if [ "$agent_status" -eq 0 ]; then
          if ! pin_line=$(grep --max-count 1 '^D ' "$reply_file"); then
            pin_line=""
          fi
        fi
        if [ -z "$pin_line" ]; then
          finished_socket="''${process_agent_sockets[$finished_pid]}"
          echo "card-pinentry: agent at $finished_socket gave no PIN:" \
            "$(tr '\n' ' ' < "$reply_file")" >&2
        fi
      done
      release
      rm --force "$reply_directory"/reply.*
      if [ -z "$pin_line" ]; then
        echo "ERR 83886179 no agent gave the PIN of the card"
        return 0
      fi
      echo "$pin_line"
      echo OK
    }
    echo "OK card-pinentry ready"
    while IFS= read -r request_line; do
      case "$request_line" in
        SETDESC\ *)
          local_description="''${request_line#SETDESC }"
          description="''${request_line#SETDESC }"
          description="''${description// /+}"
          echo OK
          ;;
        SETPROMPT\ *)
          local_prompt="''${request_line#SETPROMPT }"
          prompt="''${request_line#SETPROMPT }"
          prompt="''${prompt// /+}"
          echo OK
          ;;
        GETPIN)
          card_pin
          ;;
        SETKEYINFO\ *)
          if [ "''${request_line##*/}" = "$race_cache" ]; then
            race_request=yes
          fi
          echo OK
          ;;
        OPTION\ *)
          local_options+=("$request_line")
          echo OK
          ;;
        BYE)
          echo "OK closing connection"
          exit 0
          ;;
        *)
          echo OK
          ;;
      esac
    done
  '';
}
