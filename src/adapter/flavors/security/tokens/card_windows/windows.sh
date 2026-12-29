race_mark=cymenixos-card-race
wrong_pin_text="Wrong PIN. Each wrong PIN costs the card a try."
timeout_text="The window closed after its time ran out. Enter the PIN again."
runtime_directory="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
watcher_process=""
declare -A card_serials=()
declare -A plugged_serials=()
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
absence_report=""
failure_status=2
stop_process() {
  while [ -d "/proc/$1" ]; do
    if ! stop_text=$(kill "$1" 2>&1); then
      if [ -d "/proc/$1" ]; then
        echo "error: $program_name: process $1 not stopped: $stop_text" >&2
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
prepare_race() {
  window_registry="$runtime_directory/card-windows"
  work_directory=$(mktemp --directory)
  registry_file="$window_registry/$$"
  trap release EXIT
  trap 'exit 1' TERM INT HUP
  mkdir --parents "$window_registry"
  : > "$registry_file"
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
    card_titles+="${card_titles:+ or }$(card_title "$card_serial")"
  done
  description="Enter the $pin_title to $purpose_text.%0A%0A"
  if [ "$window_text" = "${card_serials[$1]}" ]; then
    description+="Card: $card_titles in $(machine_title "$1")%0A$touch_text"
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
    ask_window "$window_machine" "OPTION putenv=PINENTRY_USER_DATA=$race_mark" \
      "GET_PASSPHRASE --data X $(plus_text "$window_error") PIN $(plus_text "$description")"
  ) >&"$pipe_descriptor" 2>&1 &
  window_processes[$window_machine]=$!
  window_serials[$window_machine]="$window_text"
}
read_absence() {
  absent_serials=""
  for key_serial in "${key_serials[@]}"; do
    plugged_presence="${failed_serials[$key_serial]-}"
    for machine_name in "${machine_names[@]}"; do
      if [ -n "${card_serials[$machine_name]+yes}" ] &&
        [[ " ${plugged_serials[$machine_name]-} " == *" $key_serial "* ]]; then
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
    *"ERR 67108926"*)
      echo "$program_name: another window is open in $(machine_title "$1"), asked again" >&2
      ;;
    *)
      echo "$program_name: window of $(machine_title "$1") gave no PIN: $window_reply" >&2
      cancelled_windows[$1]="$finished_serials"
      ;;
  esac
}
finish_signer() {
  finished_serial="${signer_serials[$1]}"
  unset "signer_processes[$1]" "signer_serials[$1]"
  signer_outcome=failed
  judge_signer "$1" "$2"
  case "$signer_outcome" in
    signed)
      deliver_signature "$1"
      exit 0
      ;;
    untouched)
      echo "$program_name: card in $(machine_title "$1") not touched, touch asked again" >&2
      ;;
    hidden)
      echo "$program_name: another program uses the card in $(machine_title "$1"), asked again" >&2
      ;;
    wrong_pin)
      unset "card_pins[$finished_serial]"
      window_errors[$1]="$wrong_pin_text"
      ;;
    *)
      read_card "$1"
      if [ "${card_serials[$1]-}" = "$finished_serial" ]; then
        report_signer "$1"
        failed_serials[$finished_serial]=yes
        failure_status=$2
        unset "card_pins[$finished_serial]"
        card_serials[$1]=""
      fi
      ;;
  esac
}
race_windows() {
  while :; do
    for machine_name in "${machine_names[@]}"; do
      read_card "$machine_name"
    done
    arrange_windows
    if [ -z "$open_presence" ]; then
      if [ "$((${#cancelled_windows[@]} + ${#failed_serials[@]}))" -gt 0 ]; then
        echo "error: $program_name: no card signed" >&2
        exit "$failure_status"
      fi
      if [ -z "$absence_report" ]; then
        absence_report=yes
        echo "$program_name: no machine can show a window yet, waiting" >&2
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
}
