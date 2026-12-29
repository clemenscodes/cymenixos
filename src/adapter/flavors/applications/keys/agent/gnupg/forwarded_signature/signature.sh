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
race_mark=cymenixos-card-race
wrong_pin_text="Wrong PIN. Each wrong PIN costs the card a try."
timeout_text="The window closed after its time ran out. Enter the PIN again."
runtime_directory="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
window_registry="$runtime_directory/card-windows"
work_directory=$(mktemp --directory)
mkdir --parents "$window_registry"
registry_file="$window_registry/$$"
watcher_process=""
declare -A card_serials=()
declare -A joined_agents=()
declare -A window_processes=()
declare -A window_serials=()
declare -A window_errors=()
declare -A cancelled_windows=()
declare -A signer_processes=()
declare -A signer_serials=()
declare -A card_pins=()
declare -A window_pipes=()
declare -A failed_serials=()
declare -A awaited_pins=()
declare -A awaited_serials=()
absent_serials=""
key_serials=()
failure_status=2
machine_names=(local "${agent_names[@]}")
stop_process() {
  while [ -d "/proc/$1" ]; do
    if ! stop_text=$(kill "$1" 2>&1); then
      if [ -d "/proc/$1" ]; then
        echo "error: gpg-signature: process $1 not stopped: $stop_text" >&2
        return 0
      fi
    fi
    sleep 0.02
  done
}
release() {
  for release_process in "${window_processes[@]}" "${signer_processes[@]}"; do
    stop_process "$release_process"
  done
  if [ -n "$watcher_process" ]; then
    stop_process "$watcher_process"
  fi
  rm --recursive --force "$work_directory" "$registry_file"
}
trap release EXIT
trap 'exit 1' TERM INT HUP
cat > "$work_directory/payload"
: > "$registry_file"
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
  if [ -n "${signer_processes[$1]-}" ]; then
    return 0
  fi
  card_status=0
  card_requests=()
  for key_serial in "${key_serials[@]}"; do
    card_requests+=("SCD SERIALNO --demand=$key_serial")
  done
  if card_reply=$(ask_agent "$1" "GETINFO version" "${card_requests[@]}"); then
    card_status=0
  else
    card_status=$?
  fi
  if [ "$card_status" -eq 124 ]; then
    return 0
  fi
  if [[ "$card_reply" != *"D "* ]]; then
    unset "card_serials[$1]"
    return 0
  fi
  join_agent "$1"
  card_serials[$1]=""
  for key_serial in "${key_serials[@]}"; do
    if [ -z "${failed_serials[$key_serial]-}" ] && [ -z "${card_serials[$1]}" ] &&
      [[ "$card_reply" == *"S SERIALNO $key_serial"* ]]; then
      card_serials[$1]="$key_serial"
    fi
  done
}
machine_title() {
  if [ "$1" = local ]; then
    printf '%s' "$HOSTNAME"
  else
    printf '%s' "$1"
  fi
}
plus_text() {
  plain_text="${1//+/%2B}"
  printf '%s' "${plain_text// /+}"
}
close_window() {
  if [ -n "${window_processes[$1]-}" ]; then
    stop_process "${window_processes[$1]}"
    pipe_descriptor="${window_pipes[$1]}"
    exec {pipe_descriptor}<&-
    unset "window_processes[$1]" "window_serials[$1]" "window_pipes[$1]"
  fi
}
open_window() {
  window_machine="$1"
  window_text="$2"
  card_titles=""
  for card_serial in $window_text; do
    card_titles+="${card_titles:+ or }${card_serial:20:8}"
  done
  description="Enter the OpenPGP user PIN to sign a commit of $HOSTNAME.%0A%0A"
  if [ "$window_text" = "${card_serials[$1]}" ]; then
    description+="Card: $card_titles in $(machine_title "$1")%0AAfter that, touch the card."
  else
    description+="Card: $card_titles, plugged in nowhere%0A"
    description+="Insert it in $(machine_title "$1"), enter its PIN here and touch it."
  fi
  window_error="${window_errors[$window_machine]-X}"
  if [ "$window_machine" != local ]; then
    printf '%s\n' "$description" >> "$registry_file"
  fi
  window_pipe="$work_directory/$window_machine.pipe"
  mkfifo "$window_pipe"
  exec {pipe_descriptor}<> "$window_pipe"
  rm "$window_pipe"
  window_pipes[$window_machine]=$pipe_descriptor
  (
    select_agent "$window_machine"
    exec gpg-connect-agent --no-autostart \
      "OPTION putenv=PINENTRY_USER_DATA=$race_mark" \
      "GET_PASSPHRASE --data X $(plus_text "$window_error") PIN $(plus_text "$description")" \
      /bye < /dev/null
  ) >&"$pipe_descriptor" 2>&1 &
  window_processes[$window_machine]=$!
  window_serials[$window_machine]="$window_text"
}
start_signer() {
  if ! choice_reply=$(ask_agent "$1" "SCD SERIALNO --demand=${card_serials[$1]}"); then
    echo "gpg-signature: agent $1 gave no card: ${choice_reply//$'\n'/ }" >&2
    return 0
  fi
  if [[ "$choice_reply" != *"S SERIALNO ${card_serials[$1]}"* ]]; then
    return 0
  fi
  signer_serials[$1]="${card_serials[$1]}"
  signer_pin="${card_pins[${card_serials[$1]}]}"
  (
    select_agent "$1"
    exec gpg --no-autostart --pinentry-mode loopback --passphrase-fd 3 "${gpg_arguments[@]}" \
      3<<< "$signer_pin" < "$work_directory/payload"
  ) > "$work_directory/$1.out" 2> "$work_directory/$1.err" &
  signer_processes[$1]=$!
}
read_absence() {
  absent_serials=""
  for key_serial in "${key_serials[@]}"; do
    plugged_presence="${failed_serials[$key_serial]-}"
    for machine_name in "${machine_names[@]}"; do
      if [ "${card_serials[$machine_name]-}" = "$key_serial" ] ||
        [ "${signer_serials[$machine_name]-}" = "$key_serial" ]; then
        plugged_presence=yes
      fi
    done
    if [ -z "$plugged_presence" ]; then
      absent_serials+="${absent_serials:+ }$key_serial"
    fi
  done
}
assign_awaited_pin() {
  card_serial="${card_serials[$1]-}"
  if [ -z "${awaited_pins[$1]-}" ]; then
    return 0
  fi
  if [ -n "$card_serial" ]; then
    if [[ " ${awaited_serials[$1]} " == *" $card_serial "* ]]; then
      card_pins[$card_serial]="${awaited_pins[$1]}"
    fi
    unset "awaited_pins[$1]" "awaited_serials[$1]"
    return 0
  fi
  for awaited_serial in ${awaited_serials[$1]}; do
    if [[ " $absent_serials " == *" $awaited_serial "* ]]; then
      return 0
    fi
  done
  unset "awaited_pins[$1]" "awaited_serials[$1]"
}
arrange_windows() {
  open_presence=""
  read_absence
  for machine_name in "${machine_names[@]}"; do
    if [ -n "${signer_processes[$machine_name]-}" ]; then
      open_presence=yes
      continue
    fi
    if [ -z "${card_serials[$machine_name]+yes}" ]; then
      close_window "$machine_name"
      continue
    fi
    assign_awaited_pin "$machine_name"
    card_serial="${card_serials[$machine_name]}"
    if [ -n "${awaited_pins[$machine_name]-}" ]; then
      open_presence=yes
      continue
    fi
    if [ -n "$card_serial" ] && [ -n "${card_pins[$card_serial]-}" ]; then
      close_window "$machine_name"
      open_presence=yes
      start_signer "$machine_name"
      continue
    fi
    wanted_serials="${card_serial:-$absent_serials}"
    open_serials="${window_serials[$machine_name]-}"
    if [ -n "$open_serials" ] && [ "$open_serials" != "$wanted_serials" ]; then
      if [ -z "$card_serial" ] || [[ " $open_serials " != *" $card_serial "* ]]; then
        close_window "$machine_name"
      fi
    fi
    if [ -z "$wanted_serials" ] ||
      [ "${cancelled_windows[$machine_name]-}" = "$wanted_serials" ]; then
      continue
    fi
    open_presence=yes
    if [ -z "${window_processes[$machine_name]-}" ]; then
      open_window "$machine_name" "$wanted_serials"
    fi
  done
}
finish_window() {
  finished_serials="${window_serials[$1]}"
  finished_pin=""
  pipe_descriptor="${window_pipes[$1]}"
  window_reply=""
  while IFS= read -r -t 0.1 -u "$pipe_descriptor" reply_line; do
    if [ "${reply_line:0:2}" = "D " ]; then
      encoded_pin="${reply_line:2}"
      encoded_pin="${encoded_pin//\\/\\\\}"
      printf -v finished_pin '%b' "${encoded_pin//%/\\x}"
    else
      window_reply+="$reply_line "
    fi
  done
  exec {pipe_descriptor}<&-
  unset "window_processes[$1]" "window_serials[$1]" "window_errors[$1]" "window_pipes[$1]"
  if [ -n "$finished_pin" ]; then
    awaited_pins[$1]="$finished_pin"
    awaited_serials[$1]="$finished_serials"
    finished_pin=""
    return 0
  fi
  case "$window_reply" in
    *"ERR 83886142"*)
      window_errors[$1]="$timeout_text"
      ;;
    *)
      echo "gpg-signature: window of $(machine_title "$1") gave no PIN: $window_reply" >&2
      cancelled_windows[$1]="$finished_serials"
      ;;
  esac
}
finish_signer() {
  finished_serial="${signer_serials[$1]}"
  unset "signer_processes[$1]" "signer_serials[$1]"
  if [ "$2" -eq 0 ]; then
    cat "$work_directory/$1.out"
    cat "$work_directory/$1.err" >&2
    exit 0
  fi
  failure_code=0
  while read -r line_mark line_kind line_step line_code _; do
    if [ "$line_mark $line_kind $line_step" = "[GNUPG:] FAILURE sign" ]; then
      failure_code=$((line_code % 65536))
    fi
  done < "$work_directory/$1.err"
  case "$failure_code" in
    62)
      echo "gpg-signature: card in $(machine_title "$1") not touched, touch asked again" >&2
      ;;
    87)
      unset "card_pins[$finished_serial]"
      window_errors[$1]="$wrong_pin_text"
      ;;
    *)
      read_card "$1"
      if [ "${card_serials[$1]-}" = "$finished_serial" ]; then
        cat "$work_directory/$1.err" >&2
        failed_serials[$finished_serial]=yes
        failure_status=$2
        unset "card_pins[$finished_serial]"
        card_serials[$1]=""
      fi
      ;;
  esac
}
read_key_serials
if [ "${#key_serials[@]}" -eq 0 ]; then
  exec gpg "${gpg_arguments[@]}" < "$work_directory/payload"
fi
gpg --export "$signing_key" > "$work_directory/key"
while :; do
  for machine_name in "${machine_names[@]}"; do
    read_card "$machine_name"
  done
  arrange_windows
  if [ -z "$open_presence" ]; then
    if [ "$((${#cancelled_windows[@]} + ${#failed_serials[@]}))" -gt 0 ]; then
      echo "error: gpg-signature: no card signed" >&2
      exit "$failure_status"
    fi
  fi
  sleep 1 &
  watcher_process=$!
  finished_process=""
  finished_status=0
  if wait -n -p finished_process "${window_processes[@]}" "${signer_processes[@]}" \
    "$watcher_process"; then
    finished_status=0
  else
    finished_status=$?
  fi
  if [ "$finished_process" = "$watcher_process" ]; then
    watcher_process=""
    continue
  fi
  stop_process "$watcher_process"
  watcher_process=""
  for machine_name in "${machine_names[@]}"; do
    if [ "${window_processes[$machine_name]-}" = "$finished_process" ]; then
      finish_window "$machine_name"
    elif [ "${signer_processes[$machine_name]-}" = "$finished_process" ]; then
      finish_signer "$machine_name" "$finished_status"
    fi
  done
done
