gpg_arguments=("$@")
signature_request=""
signing_key=""
for gpg_argument in "${gpg_arguments[@]}"; do
  if [ -n "$signature_request" ] && [ -z "$signing_key" ]; then
    signing_key="$gpg_argument"
  fi
  if [ "$gpg_argument" = "-bsau" ]; then
    signature_request=yes
  fi
done
if [ -z "$signature_request" ]; then
  exec gpg "${gpg_arguments[@]}"
fi
unset DISPLAY WAYLAND_DISPLAY GPG_TTY
export PINENTRY_USER_DATA=cymenixos-card-race
runtime_directory="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
work_directory=$(mktemp --directory)
watcher_process=""
absence_report=""
failure_status=2
key_serials=()
machine_names=(local "${agent_names[@]}")
declare -A joined_agents=()
declare -A socket_links=()
declare -A card_serials=()
declare -A busy_readers=()
declare -A signer_processes=()
declare -A signer_requests=()
declare -A closed_requests=()
stop_process() {
  while [ -d "/proc/$1" ]; do
    if ! stop_text=$(kill "$1" 2>&1) && [ -d "/proc/$1" ]; then
      echo "error: gpg-signature: process $1 not stopped: $stop_text" >&2
      return 0
    fi
    sleep 0.02
  done
}
stop_signer() {
  if [ -n "${signer_processes[$1]-}" ]; then
    stop_process "${signer_processes[$1]}"
    unset "signer_processes[$1]" "signer_requests[$1]"
  fi
}
release() {
  for machine_name in "${machine_names[@]}"; do
    stop_signer "$machine_name"
  done
  if [ -n "$watcher_process" ]; then
    stop_process "$watcher_process"
  fi
  rm --recursive --force "$work_directory"
}
trap release EXIT
trap 'exit 1' TERM INT HUP
cat > "$work_directory/payload"
read_key_serials() {
  key_directory="$(gpgconf --list-dirs homedir)/private-keys-v1.d"
  signing_presence=""
  while IFS=: read -r -a key_fields; do
    case "${key_fields[0]}" in
      sec | ssb)
        signing_presence=""
        if [[ "${key_fields[1]}" != [er] ]] && [[ "${key_fields[11]}" == *s* ]]; then
          signing_presence=yes
        fi
        ;;
      grp)
        stub_file="$key_directory/${key_fields[9]}.key"
        if [ -n "$signing_presence" ] && [ -r "$stub_file" ]; then
          while read -r stub_mark stub_serial _; do
            if [ "$stub_mark" = "Token:" ]; then
              key_serials+=("$stub_serial")
            fi
          done < "$stub_file"
        fi
        ;;
    esac
  done < <(gpg --with-colons --with-keygrip --list-secret-keys "$signing_key")
}
select_agent() {
  if [ "$1" = local ]; then
    unset GNUPGHOME
  else
    export GNUPGHOME="$runtime_directory/gnupg-remote/$1"
  fi
}
link_agent() {
  forwarded_home="$runtime_directory/gnupg-remote/$1"
  if [ "$1" = local ] || ! [ -S "$forwarded_home/S.gpg-agent" ]; then
    return 0
  fi
  if [ -z "${socket_links[$1]-}" ]; then
    socket_links[$1]=$(GNUPGHOME="$forwarded_home" gpgconf --list-dirs agent-socket)
  fi
  if ! [ "${socket_links[$1]}" -ef "$forwarded_home/S.gpg-agent" ]; then
    GNUPGHOME="$forwarded_home" gpgconf --create-socketdir
    ln --symbolic --force --no-dereference "$forwarded_home/S.gpg-agent" "${socket_links[$1]}"
  fi
}
ask_agent() {
  asked_name="$1"
  shift
  (
    select_agent "$asked_name"
    exec timeout 3 gpg-connect-agent --no-autostart "$@" /bye < /dev/null 2>&1
  )
}
join_agent() {
  if [ -n "${joined_agents[$1]-}" ]; then
    return 0
  fi
  if [ "$1" != local ]; then
    (
      select_agent "$1"
      exec gpg --batch --quiet --no-autostart --import "$work_directory/key"
    )
  fi
  joined_agents[$1]=yes
}
read_card() {
  if [[ "${signer_requests[$1]-}" == card* ]]; then
    return 0
  fi
  link_agent "$1"
  card_status=0
  card_requests=()
  for key_serial in "${key_serials[@]}"; do
    card_requests+=("SCD SERIALNO --demand=$key_serial")
  done
  card_reply=$(ask_agent "$1" "GETINFO version" "${card_requests[@]}") || card_status=$?
  unset "busy_readers[$1]"
  if [ "$card_status" -eq 124 ]; then
    if [ -z "${card_serials[$1]+yes}" ] && [[ "$(ask_agent "$1" "GETINFO version")" == *"D "* ]]; then
      busy_readers[$1]=yes
    fi
    return 0
  fi
  if [[ "$card_reply" != *"D "* ]]; then
    unset "card_serials[$1]"
    return 0
  fi
  join_agent "$1"
  card_serials[$1]=""
  for key_serial in "${key_serials[@]}"; do
    if [[ "$card_reply" == *"S SERIALNO $key_serial"* ]]; then
      card_serials[$1]+=" $key_serial"
    fi
  done
}
release_moved_cards() {
  for card_serial in ${card_serials[$1]-}; do
    for agent_name in "${machine_names[@]}"; do
      if [ "$agent_name" != "$1" ] && [[ "${card_serials[$agent_name]-}" == *"$card_serial"* ]]; then
        stop_signer "$agent_name"
        card_serials[$agent_name]="${card_serials[$agent_name]/ $card_serial/}"
      fi
    done
  done
}
read_absence() {
  absence_text=""
  if [ "${#busy_readers[@]}" -gt 0 ]; then
    return 0
  fi
  for key_serial in "${key_serials[@]}"; do
    if [[ "${card_serials[*]}" != *"$key_serial"* ]]; then
      card_digits=$((10#${key_serial:20:8}))
      printf -v card_title '%d+%03d+%03d' "$((card_digits / 1000000))" \
        "$((card_digits / 1000 % 1000))" "$((card_digits % 1000))"
      absence_text+="++$card_title%0A"
    fi
  done
}
request_insertion() {
  insertion_text=$(TEXTDOMAINDIR="$translation_directory" gettext --domain=gnupg2 \
    "Please insert the card with serial number")
  confirmation_text="${insertion_text// /+}:%0A%0A${absence_text}"
  exec gpg-connect-agent --no-autostart "OPTION putenv=PINENTRY_USER_DATA=$PINENTRY_USER_DATA" \
    "GET_CONFIRMATION $confirmation_text" /bye < /dev/null
}
start_signer() {
  link_agent "$1"
  (
    select_agent "$1"
    if [[ "$2" == insertion* ]]; then
      request_insertion
    fi
    exec gpg --no-autostart "${gpg_arguments[@]}" < "$work_directory/payload"
  ) > "$work_directory/$1.out" 2> "$work_directory/$1.err" &
  signer_processes[$1]=$!
  signer_requests[$1]="$2"
}
arrange_signers() {
  read_absence
  for machine_name in "${machine_names[@]}"; do
    wanted_request=""
    if [ -n "${card_serials[$machine_name]-}" ]; then
      wanted_request="card${card_serials[$machine_name]}"
    elif [ -n "${card_serials[$machine_name]+yes}" ] && [ -n "$absence_text" ]; then
      wanted_request="insertion $absence_text"
    fi
    if [ "${signer_requests[$machine_name]-}" != "$wanted_request" ]; then
      stop_signer "$machine_name"
    fi
    if [ -n "$wanted_request" ] && [ -z "${signer_processes[$machine_name]-}" ] &&
      [ -z "${closed_requests[$machine_name ${wanted_request%% *}]-}" ]; then
      start_signer "$machine_name" "$wanted_request"
    fi
  done
}
read_failure() {
  failure_code=0
  while read -r line_mark line_kind line_step line_code _; do
    if [ "$line_mark $line_kind $line_step" = "[GNUPG:] FAILURE sign" ]; then
      failure_code=$((line_code % 65536))
    fi
  done < "$work_directory/$1.err"
}
finish_insertion() {
  if grep --quiet '^ERR ' "$work_directory/$1.out" &&
    ! grep --quiet --extended-regexp '^ERR (83886142|67108926) ' "$work_directory/$1.out"; then
    cat "$work_directory/$1.out" >&2
    closed_requests[$1 insertion]=yes
  fi
}
finish_signer() {
  finished_request="${signer_requests[$1]}"
  finished_serials="${card_serials[$1]-}"
  unset "signer_processes[$1]" "signer_requests[$1]"
  if [[ "$finished_request" == insertion* ]]; then
    finish_insertion "$1"
    return 0
  fi
  if [ "$2" -eq 0 ]; then
    cat "$work_directory/$1.out"
    cat "$work_directory/$1.err" >&2
    exit 0
  fi
  read_failure "$1"
  case "$failure_code" in
    62 | 87) return 0 ;;
  esac
  read_card "$1"
  if [ "$failure_code" -eq 99 ] || [ "${card_serials[$1]-}" = "$finished_serials" ]; then
    cat "$work_directory/$1.err" >&2
    closed_requests[$1 card]=yes
    failure_status=$2
  fi
}
read_key_serials
if [ "${#key_serials[@]}" -eq 0 ]; then
  gpg "${gpg_arguments[@]}" < "$work_directory/payload"
  exit 0
fi
gpg --export "$signing_key" > "$work_directory/key"
while :; do
  for machine_name in "${machine_names[@]}"; do
    read_card "$machine_name"
    release_moved_cards "$machine_name"
  done
  arrange_signers
  if [ "${#signer_processes[@]}" -eq 0 ]; then
    if [ "${#closed_requests[@]}" -gt 0 ]; then
      echo "error: gpg-signature: no card signed" >&2
      exit "$failure_status"
    fi
    if [ -z "$absence_report" ]; then
      absence_report=yes
      echo "gpg-signature: no machine can show a window yet, waiting" >&2
    fi
  fi
  sleep 1 &
  watcher_process=$!
  finished_process=""
  finished_status=0
  wait -n -p finished_process "${signer_processes[@]}" "$watcher_process" || finished_status=$?
  if [ "$finished_process" = "$watcher_process" ]; then
    watcher_process=""
    continue
  fi
  stop_process "$watcher_process"
  watcher_process=""
  for machine_name in "${machine_names[@]}"; do
    if [ "${signer_processes[$machine_name]-}" = "$finished_process" ]; then
      finish_signer "$machine_name" "$finished_status"
    fi
  done
done
