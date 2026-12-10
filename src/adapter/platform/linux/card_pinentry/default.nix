{ packages }:
let
  inherit (packages)
    coreutils
    gnugrep
    gnupg
    writeShellApplication
    ;
in
writeShellApplication {
  name = "card-pinentry";
  runtimeInputs = [
    coreutils
    gnugrep
    gnupg
  ];
  text = ''
    person_identifier="''${SUDO_UID:-$(id -u)}"
    reply_directory=$(mktemp --directory)
    agent_pids=()
    release() {
      for agent_pid in "''${agent_pids[@]}"; do
        if [ -d "/proc/$agent_pid" ]; then
          kill "$agent_pid"
        fi
      done
      rm --recursive --force "$reply_directory"
    }
    trap release EXIT
    description="PIN+of+the+card"
    prompt="PIN"
    ask_agent() {
      agent_socket="$1"
      reply_file="$2"
      gpg-connect-agent --no-autostart --raw-socket "$agent_socket" \
        "GET_PASSPHRASE --data X X $prompt $description" /bye < /dev/null > "$reply_file"
      grep --quiet '^D ' "$reply_file"
    }
    card_pin() {
      agent_pids=()
      reply_number=0
      agent_sockets=("/run/user/$person_identifier/gnupg/S.gpg-agent"
        "/run/user/$person_identifier"/gnupg-remote/*/S.gpg-agent)
      if [ -n "''${CARD_AGENT_SOCKET-}" ]; then
        agent_sockets=("$CARD_AGENT_SOCKET")
      fi
      for agent_socket in "''${agent_sockets[@]}"; do
        if [ -S "$agent_socket" ]; then
          reply_number=$((reply_number + 1))
          ask_agent "$agent_socket" "$reply_directory/reply.$reply_number" &
          agent_pids+=("$!")
        fi
      done
      answer_presence=0
      while [ "''${#agent_pids[@]}" -gt 0 ] && [ "$answer_presence" -eq 0 ]; do
        finished_pid=""
        if wait -n -p finished_pid "''${agent_pids[@]}"; then
          answer_presence=1
        fi
        remaining_pids=()
        for agent_pid in "''${agent_pids[@]}"; do
          if [ "$agent_pid" != "$finished_pid" ]; then
            remaining_pids+=("$agent_pid")
          fi
        done
        agent_pids=("''${remaining_pids[@]}")
      done
      for agent_pid in "''${agent_pids[@]}"; do
        if [ -d "/proc/$agent_pid" ]; then
          kill "$agent_pid"
        fi
      done
      agent_pids=()
      pin_line=""
      for reply_file in "$reply_directory"/reply.*; do
        if [ -f "$reply_file" ] && pin_line=$(grep --max-count 1 '^D ' "$reply_file"); then
          break
        fi
      done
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
          description="''${request_line#SETDESC }"
          description="''${description// /+}"
          echo OK
          ;;
        SETPROMPT\ *)
          prompt="''${request_line#SETPROMPT }"
          prompt="''${prompt// /+}"
          echo OK
          ;;
        GETPIN)
          card_pin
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
