gpg_arguments=("$@")
signature_request=""
for gpg_argument in "${gpg_arguments[@]}"; do
  if [ "$gpg_argument" = "-bsau" ]; then
    signature_request=1
  fi
done
if [ -z "$signature_request" ]; then
  exec gpg "${gpg_arguments[@]}"
fi
unset DISPLAY WAYLAND_DISPLAY GPG_TTY
export PINENTRY_USER_DATA=cymenixos-card-race
work_directory=$(mktemp --directory)
signer_processes=()
trap 'if [ "${#signer_processes[@]}" -gt 0 ]; then kill "${signer_processes[@]}"; fi
rm --recursive --force "$work_directory"' EXIT
cat > "$work_directory/payload"
declare -A process_agents
gpg "${gpg_arguments[@]}" < "$work_directory/payload" > "$work_directory/local.out" \
  2> "$work_directory/local.err" &
signer_processes+=("$!")
process_agents[$!]=local
for agent_name in "${agent_names[@]}"; do
  agent_home="/run/user/$(id -u)/gnupg-remote/$agent_name"
  agent_socket=$(GNUPGHOME="$agent_home" gpgconf --list-dirs agent-socket)
  if [ ! -S "$agent_socket" ]; then
    continue
  fi
  agent_status=0
  agent_reply=$(GNUPGHOME="$agent_home" timeout 3 \
    gpg-connect-agent --no-autostart "GETINFO version" /bye < /dev/null 2>&1) ||
    agent_status=$?
  case "$agent_reply" in
    *"D "*) ;;
    *)
      echo "gpg-signature: agent $agent_name unreachable, status $agent_status: $agent_reply" >&2
      continue
      ;;
  esac
  for key_file in "${key_files[@]}"; do
    GNUPGHOME="$agent_home" gpg --batch --quiet --no-autostart --import "$key_file"
  done
  GNUPGHOME="$agent_home" gpg --no-autostart "${gpg_arguments[@]}" \
    < "$work_directory/payload" > "$work_directory/$agent_name.out" \
    2> "$work_directory/$agent_name.err" &
  signer_processes+=("$!")
  process_agents[$!]=$agent_name
done
signer_status=1
while [ "${#signer_processes[@]}" -gt 0 ]; do
  finished_process=""
  if wait -n -p finished_process "${signer_processes[@]}"; then
    winner=${process_agents[$finished_process]}
    remaining_processes=()
    for signer_process in "${signer_processes[@]}"; do
      if [ "$signer_process" != "$finished_process" ]; then
        remaining_processes+=("$signer_process")
      fi
    done
    signer_processes=("${remaining_processes[@]}")
    cat "$work_directory/$winner.out"
    cat "$work_directory/$winner.err" >&2
    exit 0
  else
    signer_status=$?
    loser=${process_agents[$finished_process]}
    remaining_processes=()
    for signer_process in "${signer_processes[@]}"; do
      if [ "$signer_process" != "$finished_process" ]; then
        remaining_processes+=("$signer_process")
      fi
    done
    signer_processes=("${remaining_processes[@]}")
    if [ "${#signer_processes[@]}" -eq 0 ]; then
      cat "$work_directory/$loser.err" >&2
    fi
  fi
done
exit "$signer_status"
