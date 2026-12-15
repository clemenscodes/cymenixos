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
}
release() {
  for worker_pid in "${worker_pids[@]}"; do
    stop_worker "$worker_pid"
  done
  for gnupg_home in "$local_home" "$home/verification"; do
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
mkdir --parents "$local_home" "$staging/local"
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
local_signers=()
if GNUPGHOME="$local_home" gpg --batch --card-status > "$local_home/card"; then
  local_presence=yes
  GNUPGHOME="$local_home" import_keys
  card_list=$(GNUPGHOME="$local_home" gpg-connect-agent "SCD GETINFO card_list" /bye)
  while read -r status_word attribute serial; do
    if [ "$status_word" != S ] || [ "$attribute" != SERIALNO ]; then
      continue
    fi
    key_reply=$(GNUPGHOME="$local_home" gpg-connect-agent "SCD SWITCHCARD $serial" \
      "LEARN --force" "SCD GETATTR KEY-FPR" /bye)
    while read -r key_word key_attribute key_slot key_fingerprint; do
      if [ "$key_word" = S ] && [ "$key_attribute" = KEY-FPR ] && [ "$key_slot" = 1 ]; then
        local_signers+=("$key_fingerprint")
      fi
    done <<< "$key_reply"
  done <<< "$card_list"
else
  GNUPGHOME="$local_home" gpgconf --kill all
fi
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
sign_pending() {
  worker_name="$1"
  worker_home="$2"
  card_pin="$3"
  card_signer="${4-}"
  pin_flags=(--pinentry-mode loopback --passphrase-fd 3)
  if [ "${worker_name%%.*}" != local ]; then
    pin_flags+=(--no-autostart)
  fi
  key_flags=("${signer_flags[@]}")
  if [ -n "$card_signer" ]; then
    key_flags=(--local-user "$card_signer!")
  fi
  echo "yubikey: touch the card of $worker_name for the boot files whenever it blinks" >&2
  while IFS= read -r -d "" file; do
    target="$staging/$worker_name$file.sig"
    mkdir --parents "$(dirname "$target")"
    GNUPGHOME="$worker_home" gpg --batch --yes "${pin_flags[@]}" \
      "${key_flags[@]}" --detach-sign --output "$target" "$file" 3<<< "$card_pin" < /dev/null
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
session_pin() {
  decoded_pin=""
  account_identifier="${SUDO_UID-}"
  account_group="${SUDO_GID-}"
  if [ -z "$account_identifier" ] || [ -z "$account_group" ]; then
    return 0
  fi
  runtime_directory="/run/user/$account_identifier"
  display_name=""
  for display_socket in "$runtime_directory"/wayland-*; do
    if [ -S "$display_socket" ]; then
      display_name="${display_socket##*/}"
      break
    fi
  done
  if [ -z "$display_name" ]; then
    return 0
  fi
  pin_reply=$(printf '%s\n' "SETTITLE CymenixOS" \
    "SETDESC PIN of the card here for the boot files" "SETPROMPT PIN" GETPIN BYE |
    setpriv --reuid="$account_identifier" --regid="$account_group" --clear-groups \
      env XDG_RUNTIME_DIR="$runtime_directory" WAYLAND_DISPLAY="$display_name" \
      DBUS_SESSION_BUS_ADDRESS="unix:path=$runtime_directory/bus" \
      "$GRAPHICAL_PINENTRY")
  decode_pin "$pin_reply"
}
agent_pin() {
  decoded_pin=""
  runtime_directory="/run/user/${SUDO_UID-0}"
  agent_socket="${CARD_AGENT_SOCKET:-$runtime_directory/gnupg/S.gpg-agent}"
  if [ ! -S "$agent_socket" ]; then
    return 0
  fi
  pin_reply=$(env -u DISPLAY -u WAYLAND_DISPLAY -u TERM \
    gpg-connect-agent --no-autostart --raw-socket "$agent_socket" \
    "GET_PASSPHRASE --data X X PIN Boot+files+of+$HOSTNAME" /bye < /dev/null)
  decode_pin "$pin_reply"
}
local_pin() {
  session_pin
  if [ -z "$decoded_pin" ]; then
    agent_pin
  fi
  card_pin="$decoded_pin"
}
sign_there() {
  remote_name="$1"
  remote_home="$home/remote.$remote_name"
  pin_reply=$(env -u DISPLAY -u WAYLAND_DISPLAY -u TERM \
    GNUPGHOME="$remote_home" gpg-connect-agent --no-autostart \
    "GET_PASSPHRASE --data X X PIN Boot+files+of+$HOSTNAME" /bye < /dev/null)
  decode_pin "$pin_reply"
  card_pin="$decoded_pin"
  if [ -z "$card_pin" ]; then
    echo "error: yubikey: the agent of $remote_name gave no PIN" >&2
    return 1
  fi
  sign_pending "$remote_name" "$remote_home" "$card_pin"
}
if [ -n "$local_presence" ]; then
  local_pin
  if [ -z "$card_pin" ]; then
    echo "error: yubikey: the agent gave no PIN for the cards here" >&2
  elif [ "${#local_signers[@]}" -eq 0 ]; then
    sign_pending local "$local_home" "$card_pin" &
    worker_pids+=("$!")
    worker_names+=(local)
  else
    for signer_index in "${!local_signers[@]}"; do
      sign_pending "local.$signer_index" "$local_home" "$card_pin" \
        "${local_signers[$signer_index]}" &
      worker_pids+=("$!")
      worker_names+=("local.$signer_index")
    done
  fi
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
while IFS= read -r -d "" file; do
  cp "$staging/$winner$file.sig" "$file.sig"
done < "$pending"
echo "yubikey: signed by the card $winner" >&2
