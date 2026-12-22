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
watcher_process=""
trap 'kill "${signer_processes[@]}" "$watcher_process" 2> /dev/null || true
rm --recursive --force "$work_directory"' EXIT
cat > "$work_directory/payload"
declare -A process_agents
declare -A joined_agents
start_signer() {
  signer_name="$1"
  if [ "$signer_name" = local ]; then
    gpg "${gpg_arguments[@]}" < "$work_directory/payload" > "$work_directory/local.out" \
      2> "$work_directory/local.err" &
  else
    GNUPGHOME="/run/user/$(id -u)/gnupg-remote/$signer_name" gpg --no-autostart \
      "${gpg_arguments[@]}" < "$work_directory/payload" \
      > "$work_directory/$signer_name.out" 2> "$work_directory/$signer_name.err" &
  fi
  signer_processes+=("$!")
  process_agents[$!]=$signer_name
}
join_agents() {
  for agent_name in "${agent_names[@]}"; do
    if [ -n "${joined_agents[$agent_name]-}" ]; then
      continue
    fi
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
        if [ "$1" = report ]; then
          echo "gpg-signature: agent $agent_name unreachable, status $agent_status: $agent_reply" >&2
        fi
        continue
        ;;
    esac
    for key_file in "${key_files[@]}"; do
      GNUPGHOME="$agent_home" gpg --batch --quiet --no-autostart --import "$key_file"
    done
    joined_agents[$agent_name]=yes
    start_signer "$agent_name"
  done
}
start_signer local
join_agents report
sleep 2 &
watcher_process=$!
signer_status=1
while [ "${#signer_processes[@]}" -gt 0 ]; do
  finished_process=""
  wait_status=0
  wait -n -p finished_process "${signer_processes[@]}" "$watcher_process" || wait_status=$?
  if [ "$finished_process" = "$watcher_process" ]; then
    join_agents silence
    sleep 2 &
    watcher_process=$!
    continue
  fi
  remaining_processes=()
  for signer_process in "${signer_processes[@]}"; do
    if [ "$signer_process" != "$finished_process" ]; then
      remaining_processes+=("$signer_process")
    fi
  done
  signer_processes=("${remaining_processes[@]}")
  if [ "$wait_status" -eq 0 ]; then
    winner=${process_agents[$finished_process]}
    cat "$work_directory/$winner.out"
    cat "$work_directory/$winner.err" >&2
    exit 0
  fi
  signer_status=$wait_status
  loser=${process_agents[$finished_process]}
  failure_line=$(grep '^\[GNUPG:\] FAILURE sign ' "$work_directory/$loser.err" || true)
  failure_code=${failure_line##* }
  if [ -n "$failure_code" ] && [ $((failure_code % 65536)) -eq 87 ]; then
    start_signer "$loser"
    continue
  fi
  if [ "${#signer_processes[@]}" -eq 0 ]; then
    cat "$work_directory/$loser.err" >&2
  fi
done
exit "$signer_status"
