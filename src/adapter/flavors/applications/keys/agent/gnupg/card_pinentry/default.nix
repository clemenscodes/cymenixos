{
  packages,
  identifier_variables,
  display_prompt,
}:
let
  inherit (packages)
    coreutils
    gnugrep
    gnupg
    util-linux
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
    util-linux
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
    error_text="X"
    local_description="PIN of the card"
    local_prompt="PIN"
    local_error=""
    local_options=()
    race_cache=cymenixos-card-race
    race_request=""
    card_request=""
    foreign_window() {
      for registry_file in "/run/user/$account_identifier"/card-windows/*; do
        if [ -r "$registry_file" ] && [ -d "/proc/''${registry_file##*/}" ] &&
          grep --quiet --fixed-strings --line-regexp -- "$local_description" "$registry_file"; then
          return 0
        fi
      done
      return 1
    }
    if [ "''${PINENTRY_USER_DATA-}" = "$race_cache" ]; then
      race_request=yes
    fi
    agent_answers() {
      gpg-connect-agent --no-autostart --raw-socket "$1" /bye > /dev/null 2>&1
    }
    display_pinentry() {
      runtime_directory="/run/user/$account_identifier"
      display_variables=(
        "XDG_RUNTIME_DIR=$runtime_directory"
        "WAYLAND_DISPLAY=''${1##*/}"
        "DBUS_SESSION_BUS_ADDRESS=unix:path=$runtime_directory/bus"
      )
      if [ "$(id -u)" = "$account_identifier" ]; then
        exec env "''${display_variables[@]}" ${display_prompt}
      else
        exec setpriv --reuid="$account_identifier" --regid="$(id -g "$account_identifier")" \
          --clear-groups env "''${display_variables[@]}" ${display_prompt}
      fi
    }
    timeout_text="The window closed after its time ran out. Enter the PIN again."
    agent_request() {
      request_kind="$1"
      is_round_repeated=yes
      while [ -n "$is_round_repeated" ]; do
        agent_round "$request_kind"
      done
      local_error=""
      error_text="X"
      case "$request_kind" in
        GETPIN)
          if [ -z "$answer_line" ]; then
            echo "ERR 83886179 no agent gave the PIN of the card"
            return 0
          fi
          echo "$answer_line"
          echo OK
          ;;
        CONFIRM)
          if [ -z "$answer_line" ]; then
            echo "ERR 83886179 no agent confirmed"
            return 0
          fi
          echo OK
          ;;
        *)
          echo OK
          ;;
      esac
    }
    agent_round() {
      request_kind="$1"
      release
      is_timed_out=""
      is_cancelled=""
      declare -A reply_files=()
      declare -A process_agent_sockets=()
      reply_index=0
      remote_sockets=()
      for remote_socket in "/run/user/$account_identifier"/gnupg-remote/*/S.gpg-agent; do
        if [ -S "$remote_socket" ] && agent_answers "$remote_socket"; then
          remote_sockets+=("$remote_socket")
        fi
      done
      agent_sockets=()
      if [ -z "''${CARD_LOCAL_PINENTRY-}" ]; then
        agent_sockets=("/run/user/$account_identifier/gnupg/S.gpg-agent")
      fi
      fan_out=yes
      if [ -n "$race_request" ] || [ -n "$card_request" ]; then
        fan_out=""
      fi
      if [ -n "$fan_out" ]; then
        agent_sockets+=("''${remote_sockets[@]}")
        if [ -n "''${CARD_AGENT_SOCKET-}" ]; then
          location_presence=""
          for agent_socket in "''${agent_sockets[@]}"; do
            if [ "$agent_socket" -ef "$CARD_AGENT_SOCKET" ]; then
              location_presence=yes
            fi
          done
          if [ -z "$location_presence" ]; then
            agent_sockets+=("$CARD_AGENT_SOCKET")
          fi
        fi
      fi
      display_socket=""
      if [ "$request_kind" != GETPIN ] && [ -z "''${CARD_LOCAL_PINENTRY-}" ]; then
        for wayland_socket in "/run/user/$account_identifier"/wayland-[0-9] \
          "/run/user/$account_identifier"/wayland-[0-9][0-9]; do
          if [ -S "$wayland_socket" ]; then
            display_socket="$wayland_socket"
            break
          fi
        done
      fi
      if [ -n "$display_socket" ]; then
        agent_sockets=("''${agent_sockets[@]:1}")
        reply_index=$((reply_index + 1))
        reply_file="$reply_directory/reply.$reply_index"
        {
          echo "SETDESC $local_description"
          echo "$request_kind"
          echo BYE
        } | display_pinentry "$display_socket" > "$reply_file" &
        agent_pids+=("$!")
        reply_files[$!]="$reply_file"
        process_agent_sockets[$!]="the display of this machine"
      fi
      if [ -n "''${CARD_LOCAL_PINENTRY-}" ]; then
        reply_index=$((reply_index + 1))
        reply_file="$reply_directory/reply.$reply_index"
        {
          for local_option in "''${local_options[@]}"; do
            echo "$local_option"
          done
          echo "SETDESC $local_description"
          if [ "$request_kind" = GETPIN ]; then
            echo "SETPROMPT $local_prompt"
            if [ -n "$local_error" ]; then
              echo "SETERROR $local_error"
            fi
          fi
          echo "$request_kind"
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
          if [ "$request_kind" = GETPIN ]; then
            gpg-connect-agent --no-autostart --raw-socket "$agent_socket" \
              "OPTION putenv=PINENTRY_USER_DATA=$race_cache" \
              "CLEAR_PASSPHRASE $race_cache" \
              "GET_PASSPHRASE --data $race_cache $error_text $prompt $description" /bye \
              < /dev/null > "$reply_file" &
          else
            gpg-connect-agent --no-autostart --raw-socket "$agent_socket" \
              "OPTION putenv=PINENTRY_USER_DATA=$race_cache" \
              "GET_CONFIRMATION $description" /bye \
              < /dev/null > "$reply_file" &
          fi
          agent_pids+=("$!")
          reply_files[$!]="$reply_file"
          process_agent_sockets[$!]="$agent_socket"
        else
          echo "card-pinentry: no agent at $agent_socket" >&2
        fi
      done
      watch_caller &
      watcher_pid="$!"
      answer_line=""
      while [ "''${#agent_pids[@]}" -gt 0 ] && [ -z "$answer_line" ]; do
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
        reply_errors=$(grep '^ERR' "$reply_file" | grep --invert-match '^ERR 83886254' || true)
        if [ "$agent_status" -eq 0 ]; then
          if [ "$request_kind" = GETPIN ]; then
            if ! answer_line=$(grep --max-count 1 '^D ' "$reply_file"); then
              answer_line=""
            fi
          elif [ "$request_kind" = CONFIRM ] && [ -z "$reply_errors" ]; then
            answer_line=OK
          fi
        fi
        if [ -z "$answer_line" ] && [ "$request_kind" != MESSAGE ]; then
          finished_socket="''${process_agent_sockets[$finished_pid]}"
          if grep --quiet --extended-regexp '^ERR (83886142|67108926)' "$reply_file"; then
            is_timed_out=yes
          else
            echo "card-pinentry: agent at $finished_socket gave no answer:" \
              "''${reply_errors//$'\n'/ }" >&2
          fi
          if grep --quiet '^ERR 83886179' "$reply_file"; then
            is_cancelled=yes
          fi
        fi
      done
      release
      rm --force "$reply_directory"/reply.*
      is_round_repeated=""
      if [ -z "$answer_line" ] && [ "$request_kind" != MESSAGE ] &&
        [ -n "$is_timed_out" ] && [ -z "$is_cancelled" ]; then
        echo "card-pinentry: the window closed after its time ran out; it asks again" >&2
        local_error="$timeout_text"
        error_text="''${timeout_text// /+}"
        is_round_repeated=yes
      fi
    }
    echo "OK card-pinentry ready"
    while IFS= read -r request_line; do
      case "$request_line" in
        SETDESC\ *)
          local_description="''${request_line#SETDESC }"
          description="''${request_line#SETDESC }"
          description="''${description// /+}"
          card_request=""
          if [ -n "''${CARD_LOCAL_PINENTRY-}" ] &&
            [[ "$local_description" =~ [0-9]{2}\ [0-9]{3}\ [0-9]{3} ]]; then
            card_request=yes
          fi
          echo OK
          ;;
        SETPROMPT\ *)
          local_prompt="''${request_line#SETPROMPT }"
          prompt="''${request_line#SETPROMPT }"
          prompt="''${prompt// /+}"
          echo OK
          ;;
        SETERROR\ *)
          local_error="''${request_line#SETERROR }"
          error_text="''${request_line#SETERROR }"
          error_text="''${error_text// /+}"
          echo OK
          ;;
        GETPIN | CONFIRM | MESSAGE)
          if [ -n "''${CARD_LOCAL_PINENTRY-}" ] && foreign_window; then
            echo "ERR 83886179 the card of this window is plugged in elsewhere"
          else
            agent_request "$request_line"
          fi
          ;;
        CONFIRM\ *)
          agent_request CONFIRM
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
        GETINFO\ pid)
          echo "D $$"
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
