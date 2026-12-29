home=/run/cymenixos/token_signature/file
signer_flags=()
public_keys=()
exclusions=()
while [ "$#" -gt 0 ]; do
  case "$1" in
  --signer)
    signer_flags=(--local-user "$2")
    shift 2
    ;;
  --public-key)
    public_keys+=("$2")
    shift 2
    ;;
  --exclusion)
    exclusions+=(! -name "$2")
    shift 2
    ;;
  --)
    shift
    break
    ;;
  *)
    break
    ;;
  esac
done
local_home="$home/local"
staging="$home/staging"
pending="$home/pending"
local_presence=""
remote_names=()
remote_links=()
worker_pids=()
worker_names=()
window_pids=()
stop_worker() {
  local worker_pid="$1"
  local child_text=""
  local child_pids=()
  local child_pid
  if [ -z "$worker_pid" ] || [ ! -d "/proc/$worker_pid" ]; then
    return 0
  fi
  kill -STOP "$worker_pid"
  if [ -r "/proc/$worker_pid/task/$worker_pid/children" ]; then
    child_text=$(cat "/proc/$worker_pid/task/$worker_pid/children")
  fi
  read -r -a child_pids <<< "$child_text"
  for child_pid in "${child_pids[@]}"; do
    stop_worker "$child_pid"
  done
  if [ -d "/proc/$worker_pid" ]; then
    kill -KILL "$worker_pid"
  fi
  wait "$worker_pid" 2> /dev/null || true
}
release() {
  for worker_pid in "${worker_pids[@]}"; do
    stop_worker "$worker_pid"
  done
  for gnupg_home in "$local_home" "$home/verification" "$home"/reader.*; do
    if [ -d "$gnupg_home" ]; then
      GNUPGHOME="$gnupg_home" gpgconf --kill all
    fi
  done
  for remote_link in "${remote_links[@]}"; do
    rm --force "$remote_link"
  done
  rm --recursive --force "$home"
}
trap release EXIT
rm --recursive --force "$home"
mkdir --parents "$local_home" "$staging"
chmod 0700 "$home" "$local_home"
: > "$pending"
verification_home="$home/verification"
mkdir --parents "$verification_home"
chmod 0700 "$verification_home"
for public_key in "${public_keys[@]}"; do
  gpg --homedir "$verification_home" --batch --quiet --import "$public_key"
done
signature_validity() {
  [ -e "$1.sig" ] && [ "${#public_keys[@]}" -gt 0 ] &&
    gpg --homedir "$verification_home" --batch --quiet --verify "$1.sig" "$1" > /dev/null 2>&1
}
for directory in "$@"; do
  if [ ! -d "$directory" ]; then
    continue
  fi
  find "$directory" -type f -name '*.sig' -print0 |
    while IFS= read -r -d "" signature; do
      if [ ! -e "${signature%.sig}" ]; then
        rm "$signature"
      fi
    done
  find "$directory" -type f ! -name '*.sig' "${exclusions[@]}" -print0 |
    while IFS= read -r -d "" file; do
      if ! signature_validity "$file"; then
        printf '%s\0' "$file" >> "$pending"
      fi
    done
done
if [ ! -s "$pending" ]; then
  exit 0
fi
import_keys() {
  for public_key in "${public_keys[@]}"; do
    gpg --batch --quiet --import "$public_key"
  done
}
printf 'allow-loopback-pinentry\n' > "$local_home/gpg-agent.conf"
printf 'disable-ccid\npcsc-shared\n' > "$local_home/scdaemon.conf"
account_agent="/run/user/${SUDO_UID-0}/gnupg/S.gpg-agent"
if [ -n "${SUDO_UID-}" ] && [ -n "${SUDO_GID-}" ] && [ -S "$account_agent" ] &&
  ! setpriv --reuid="$SUDO_UID" --regid="$SUDO_GID" --clear-groups gpg-connect-agent \
    --no-autostart --raw-socket "$account_agent" "SCD KILLSCD" /bye > /dev/null; then
  echo "yubikey: the agent at $account_agent retained its card" >&2
fi
reader_homes=()
reader_serials=()
reader_limit=8
for ((reader_index = 0; reader_index < reader_limit; reader_index++)); do
  reader_home="$home/reader.$reader_index"
  mkdir --parents "$reader_home" "$staging/reader.$reader_index"
  chmod 0700 "$reader_home"
  printf 'allow-loopback-pinentry\nscdaemon-program %s\n' "$SCDAEMON_PROGRAM" \
    > "$reader_home/gpg-agent.conf"
  printf 'disable-ccid\npcsc-shared\nreader-port %s\n' "$reader_index" \
    > "$reader_home/scdaemon.conf"
  if ! GNUPGHOME="$reader_home" gpg --batch --card-status > "$reader_home/card" 2> /dev/null; then
    GNUPGHOME="$reader_home" gpgconf --kill all
    continue
  fi
  serial_reply=$(GNUPGHOME="$reader_home" gpg-connect-agent "SCD SERIALNO" /bye)
  reader_serial=""
  while read -r status_word attribute serial; do
    if [ "$status_word" = S ] && [ "$attribute" = SERIALNO ]; then
      reader_serial="$serial"
    fi
  done <<< "$serial_reply"
  GNUPGHOME="$reader_home" import_keys
  reader_homes+=("$reader_home")
  reader_serials+=("$reader_serial")
  local_presence=yes
done
runtime_directory="/run/user/${SUDO_UID-0}"
for socket_candidate in "$runtime_directory/gnupg/S.gpg-agent.remote" \
  "$runtime_directory"/gnupg-remote/*/S.gpg-agent; do
  if [ ! -S "$socket_candidate" ] ||
    ! gpg-connect-agent --no-autostart --raw-socket "$socket_candidate" \
      /bye > /dev/null; then
    continue
  fi
  if [ "$socket_candidate" = "$runtime_directory/gnupg/S.gpg-agent.remote" ]; then
    remote_name=forwarded
  else
    machine_directory="${socket_candidate%/S.gpg-agent}"
    remote_name="${machine_directory##*/}"
  fi
  remote_home="$home/remote.$remote_name"
  mkdir --parents "$remote_home" "$staging/$remote_name"
  chmod 0700 "$remote_home"
  remote_link=$(GNUPGHOME="$remote_home" gpgconf --list-dirs agent-socket)
  mkdir --parents "$(dirname "$remote_link")"
  ln --symbolic --force "$socket_candidate" "$remote_link"
  remote_links+=("$remote_link")
  GNUPGHOME="$remote_home" import_keys
  remote_names+=("$remote_name")
done
if [ -z "$local_presence" ] && [ "${#remote_names[@]}" -eq 0 ]; then
  echo "error: yubikey: no card here and no forwarded agent" >&2
  exit 1
fi
card_numbers=""
for reader_serial in "${reader_serials[@]}"; do
  card_numbers+="${card_numbers:+, }${reader_serial:20:8}"
done
card_line="Cards: ${card_numbers:-the cards of the forwarded agent}"
applet_lines="Applet: OpenPGP%0AKey: signature%0A$card_line"
purpose_text="sign the boot files of $HOSTNAME"
heading_lines="${CYMENIXOS_WINDOW_HEADING-}"
heading_lines="${heading_lines//$'\n'/%0A}"
heading_step="${CYMENIXOS_WINDOW_STEP:-0}"
pin_heading="${heading_lines//\{step\}/$heading_step}"
touch_heading="${heading_lines//\{step\}/$((heading_step + 1))}"
pin_text="${pin_heading:+$pin_heading%0A%0A}Enter the OpenPGP user PIN to $purpose_text.%0A%0A$applet_lines"
pin_text+="%0A%0AAfter that, a second window asks you to touch a card."
touch_text="${touch_heading:+$touch_heading%0A%0A}Touch a blinking card to $purpose_text.%0A%0A$applet_lines"
touch_text+="%0A%0AA single touch signs all files."
touch_text+="%0AAny other blinking card stops by itself after its timeout."
touch_text+=" You don't need to touch it."
wrong_pin_text="Wrong PIN. Each wrong PIN costs the card a try."
timeout_text="The window closed after its time ran out. Enter the PIN again."
sign_pending() {
  worker_name="$1"
  worker_home="$2"
  card_pin="$3"
  pin_flags=(--pinentry-mode loopback --passphrase-fd 3)
  if [ "${worker_name%%.*}" != reader ]; then
    pin_flags+=(--no-autostart)
  fi
  key_flags=("${signer_flags[@]}")
  error_file="$staging/$worker_name.error"
  echo "yubikey: touch the card of $worker_name for the boot files whenever it blinks" >&2
  while IFS= read -r -d "" file; do
    target="$staging/$worker_name$file.sig"
    mkdir --parents "$(dirname "$target")"
    if ! LC_ALL=C GNUPGHOME="$worker_home" gpg --batch --yes "${pin_flags[@]}" \
      "${key_flags[@]}" --detach-sign --output "$target" "$file" 3<<< "$card_pin" \
      < /dev/null 2> "$error_file"; then
      cat "$error_file" >&2
      if grep --quiet --fixed-strings "Bad PIN" "$error_file"; then
        return 2
      fi
      return 1
    fi
  done < "$pending"
}
decode_pin() {
  decoded_pin=""
  while IFS= read -r reply_line; do
    if [ "${reply_line:0:2}" = "D " ]; then
      printf -v decoded_pin '%b' "${reply_line:2}"
    fi
  done <<< "${1//%/\\x}"
}
plus_text() {
  local text="${1//+/%2B}"
  printf '%s' "${text// /+}"
}
session_display() {
  display_name=""
  account_identifier="${SUDO_UID-}"
  account_group="${SUDO_GID-}"
  runtime_directory="/run/user/$account_identifier"
  if [ -z "$account_identifier" ] || [ -z "$account_group" ]; then
    return 0
  fi
  for display_socket in "$runtime_directory"/wayland-[0-9] "$runtime_directory"/wayland-[0-9][0-9]; do
    if [ -S "$display_socket" ]; then
      display_name="${display_socket##*/}"
      break
    fi
  done
}
session_pinentry() {
  setpriv --reuid="$account_identifier" --regid="$account_group" --clear-groups \
    env XDG_RUNTIME_DIR="$runtime_directory" WAYLAND_DISPLAY="$display_name" \
    DBUS_SESSION_BUS_ADDRESS="unix:path=$runtime_directory/bus" \
    "$GRAPHICAL_PINENTRY"
}
session_pin() {
  decoded_pin=""
  session_display
  if [ -z "$display_name" ]; then
    return 0
  fi
  error_requests=()
  if [ -n "$1" ]; then
    error_requests=("SETERROR $1")
  fi
  pin_reply=$(printf '%s\n' "SETTITLE CymenixOS" \
    "SETDESC $pin_text" "SETPROMPT PIN" \
    "${error_requests[@]}" GETPIN BYE | session_pinentry)
  decode_pin "$pin_reply"
}
local_agent_socket() {
  runtime_directory="/run/user/${SUDO_UID-0}"
  printf '%s' "${CARD_AGENT_SOCKET:-$runtime_directory/gnupg/S.gpg-agent}"
}
agent_pin() {
  decoded_pin=""
  agent_socket=$(local_agent_socket)
  if [ ! -S "$agent_socket" ]; then
    return 0
  fi
  pin_error=X
  if [ -n "$1" ]; then
    pin_error=$(plus_text "$1")
  fi
  pin_reply=$(env -u DISPLAY -u WAYLAND_DISPLAY -u TERM \
    gpg-connect-agent --no-autostart --raw-socket "$agent_socket" \
    "GET_PASSPHRASE --data X $pin_error PIN $(plus_text "$pin_text")" /bye < /dev/null)
  decode_pin "$pin_reply"
}
local_pin() {
  session_pin "$1"
  if [ -z "$decoded_pin" ]; then
    agent_pin "$1"
  fi
  card_pin="$decoded_pin"
}
local_window() {
  session_display
  if [ -n "$display_name" ]; then
    printf '%s\n' "SETTITLE CymenixOS" "SETDESC $touch_text" MESSAGE BYE |
      session_pinentry > /dev/null 2>&1 &
    window_pids+=("$!")
    return 0
  fi
  agent_socket=$(local_agent_socket)
  if [ -S "$agent_socket" ]; then
    env -u DISPLAY -u WAYLAND_DISPLAY -u TERM \
      gpg-connect-agent --no-autostart --raw-socket "$agent_socket" \
      "OPTION putenv=PINENTRY_USER_DATA=cymenixos-card-race" \
      "GET_CONFIRMATION $(plus_text "$touch_text")" /bye < /dev/null > /dev/null 2>&1 &
    window_pids+=("$!")
  fi
}
close_windows() {
  for window_pid in "${window_pids[@]}"; do
    stop_worker "$window_pid"
  done
  window_pids=()
}
pin_check() {
  printf '%s\n' "OPTION pinentry-mode=loopback" "/let card_pin $card_pin" \
    "/definq PASSPHRASE card_pin" "SCD CHECKPIN $2" /bye |
    GNUPGHOME="$1" gpg-connect-agent 2>&1
}
sign_here() {
  pin_error=""
  while :; do
    local_pin "$pin_error"
    if [ -z "$card_pin" ] && [[ "$pin_reply" =~ ERR\ (83886142|67108926) ]]; then
      echo "yubikey: the window for the cards here closed after its time ran out; it asks again" >&2
      pin_error="$timeout_text"
      continue
    fi
    if [ -z "$card_pin" ]; then
      echo "error: yubikey: the agent gave no PIN for the cards here" >&2
      return 1
    fi
    check_reply=""
    if [ "${#reader_homes[@]}" -gt 0 ]; then
      check_reply=$(pin_check "${reader_homes[0]}" "${reader_serials[0]}" || true)
    fi
    if [[ "$check_reply" != *"Bad PIN"* ]]; then
      break
    fi
    echo "yubikey: the card ${reader_serials[0]} refused the PIN; it asks again" >&2
    pin_error="$wrong_pin_text"
  done
  local_window
  here_pids=()
  here_names=()
  for reader_position in "${!reader_homes[@]}"; do
    reader_home="${reader_homes[$reader_position]}"
    sign_pending "${reader_home##*/}" "$reader_home" "$card_pin" &
    here_pids+=("$!")
    here_names+=("${reader_home##*/}")
  done
  while [ "${#here_pids[@]}" -gt 0 ]; do
    finished=""
    if wait -n -p finished "${here_pids[@]}"; then
      for position in "${!here_pids[@]}"; do
        if [ "${here_pids[$position]}" = "$finished" ]; then
          printf '%s' "${here_names[$position]}" > "$staging/here.winner"
        fi
      done
      for here_pid in "${here_pids[@]}"; do
        stop_worker "$here_pid"
      done
      close_windows
      return 0
    fi
    remaining_pids=()
    remaining_names=()
    for position in "${!here_pids[@]}"; do
      if [ "${here_pids[$position]}" != "$finished" ]; then
        remaining_pids+=("${here_pids[$position]}")
        remaining_names+=("${here_names[$position]}")
      fi
    done
    here_pids=("${remaining_pids[@]}")
    here_names=("${remaining_names[@]}")
  done
  close_windows
  return 1
}
sign_there() {
  remote_name="$1"
  remote_home="$home/remote.$remote_name"
  pin_error=X
  while :; do
    pin_reply=$(env -u DISPLAY -u WAYLAND_DISPLAY -u TERM \
      GNUPGHOME="$remote_home" gpg-connect-agent --no-autostart \
      "GET_PASSPHRASE --data X $pin_error PIN $(plus_text "$pin_text")" /bye < /dev/null)
    decode_pin "$pin_reply"
    card_pin="$decoded_pin"
    if [ -z "$card_pin" ] && [[ "$pin_reply" =~ ERR\ (83886142|67108926) ]]; then
      echo "yubikey: the window of $remote_name closed after its time ran out; it asks again" >&2
      pin_error=$(plus_text "$timeout_text")
      continue
    fi
    if [ -z "$card_pin" ]; then
      echo "error: yubikey: the agent of $remote_name gave no PIN" >&2
      return 1
    fi
    env -u DISPLAY -u WAYLAND_DISPLAY -u TERM \
      GNUPGHOME="$remote_home" gpg-connect-agent --no-autostart \
      "OPTION putenv=PINENTRY_USER_DATA=cymenixos-card-race" \
      "GET_CONFIRMATION $(plus_text "$touch_text")" /bye < /dev/null > /dev/null 2>&1 &
    window_pids+=("$!")
    signing_status=0
    sign_pending "$remote_name" "$remote_home" "$card_pin" || signing_status=$?
    close_windows
    if [ "$signing_status" -ne 2 ]; then
      return "$signing_status"
    fi
    echo "yubikey: the card of $remote_name refused the PIN; it asks again" >&2
    pin_error=$(plus_text "$wrong_pin_text")
  done
}
if [ -n "$local_presence" ]; then
  sign_here &
  worker_pids+=("$!")
  worker_names+=(here)
fi
for remote_name in "${remote_names[@]}"; do
  sign_there "$remote_name" &
  worker_pids+=("$!")
  worker_names+=("$remote_name")
done
echo "yubikey: the agents of ${worker_names[*]} race to sign" >&2
winner=""
while [ -z "$winner" ]; do
  if [ "${#worker_pids[@]}" -eq 0 ]; then
    echo "error: yubikey: no card signed" >&2
    exit 1
  fi
  finished=""
  if wait -n -p finished "${worker_pids[@]}"; then
    finished_status=0
  else
    finished_status=$?
  fi
  remaining_pids=()
  remaining_names=()
  for position in "${!worker_pids[@]}"; do
    if [ "${worker_pids[$position]}" = "$finished" ]; then
      if [ "$finished_status" -eq 0 ]; then
        winner="${worker_names[$position]}"
      fi
    else
      remaining_pids+=("${worker_pids[$position]}")
      remaining_names+=("${worker_names[$position]}")
    fi
  done
  worker_pids=("${remaining_pids[@]}")
  worker_names=("${remaining_names[@]}")
done
for worker_pid in "${worker_pids[@]}"; do
  disown "$worker_pid"
  stop_worker "$worker_pid"
done
worker_pids=()
if [ "$winner" = here ]; then
  winner=$(cat "$staging/here.winner")
fi
while IFS= read -r -d "" file; do
  cp "$staging/$winner$file.sig" "$file.sig"
done < "$pending"
echo "yubikey: signed by the card $winner" >&2
