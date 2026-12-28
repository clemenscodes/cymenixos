signer_key=""
while [ "$#" -gt 0 ]; do
  case "$1" in
  --key)
    signer_key="$2"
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
image_files=("$@")
key_identifier=""
IFS=';' read -r -a key_attributes <<< "${signer_key#pkcs11:}"
for key_attribute in "${key_attributes[@]}"; do
  if [ -z "$key_identifier" ] && [ "${key_attribute%%=*}" = id ]; then
    key_identifier="${key_attribute#id=}"
    key_identifier="${key_identifier//%/}"
  fi
done
if [ -z "$key_identifier" ]; then
  echo "error: yubikey: no id in the key $signer_key" >&2
  exit 1
fi
if [ "${#image_files[@]}" -eq 0 ]; then
  exit 0
fi
signature_directory=/run/cymenixos/token_signature/image
rm --recursive --force "$signature_directory"
install --directory --mode 0700 "$signature_directory"
trap 'rm --recursive --force "$signature_directory"' EXIT
card_release() {
  if [ -S "$1" ] && ! setpriv --reuid="${SUDO_UID-0}" --regid="${SUDO_GID-0}" --clear-groups \
    gpg-connect-agent --no-autostart --raw-socket "$1" "SCD KILLSCD" /bye > /dev/null; then
    echo "yubikey: the agent at $1 retained its card" >&2
  fi
}
card_presence() {
  pkcs11-tool --module "$1" --list-token-slots | grep --quiet YubiKey
}
stop_tree() {
  local tree_pid="$1"
  local child_text=""
  local child_pids=()
  local child_pid
  if [ ! -d "/proc/$tree_pid" ]; then
    return 0
  fi
  kill -STOP "$tree_pid"
  if [ -r "/proc/$tree_pid/task/$tree_pid/children" ]; then
    child_text=$(cat "/proc/$tree_pid/task/$tree_pid/children")
  fi
  read -r -a child_pids <<< "$child_text"
  for child_pid in "${child_pids[@]}"; do
    stop_tree "$child_pid"
  done
  if [ -d "/proc/$tree_pid" ]; then
    kill -KILL "$tree_pid"
  fi
}
card_tokens() {
  pkcs11-tool --module "$1" --list-token-slots | awk '
    /token label/ { label = $0; sub(/^[^:]*: */, "", label) }
    /serial num/ { serial = $NF; if (label ~ /YubiKey/) print serial, label; label = "" }
  '
}
token_signature() {
  token_serial="$1"
  token_label="$2"
  token_directory="$worker_directory/token.$token_serial"
  install --directory --mode 0700 "$token_directory"
  pin_error=X
  while :; do
    pin_reply=$(setpriv --reuid="${SUDO_UID-0}" --regid="${SUDO_GID-0}" --clear-groups \
      gpg-connect-agent --no-autostart --raw-socket "$agent_socket" \
      "GET_PASSPHRASE --data X $pin_error PIN PIN+of+the+card+$token_serial+in+$card_machine+for+the+boot+of+$HOSTNAME" \
      /bye < /dev/null)
    if pin_line=$(grep --max-count 1 '^D ' <<< "$pin_reply"); then
      break
    fi
    if [[ "$pin_reply" != *"ERR 83886142"* ]]; then
      echo "error: yubikey: the agent in $card_machine gave no PIN for the card $token_serial" >&2
      return 1
    fi
    echo "yubikey: the window in $card_machine closed after its time ran out; it asks again" >&2
    pin_error="The+window+closed+after+its+time+ran+out.+Enter+the+PIN+again."
  done
  encoded_pin="${pin_line:2}"
  printf -v pin_text '%b' "${encoded_pin//%/\\x}"
  (umask 0077 && printf '%s\n' "$pin_text" > "$token_directory/pin")
  pin_text=""
  sed --expression "s|@module@|$worker_module|" \
    --expression "s|@pin@|$token_directory/pin|" "$PROVIDER_TEMPLATE" \
    > "$token_directory/openssl.cnf"
  pkcs11-tool --module "$worker_module" --token-label "$token_label" --read-object --type cert \
    --id "$key_identifier" --output-file "$token_directory/certificate.der" || return 1
  openssl x509 -inform DER -in "$token_directory/certificate.der" \
    -out "$token_directory/certificate.pem" || return 1
  token_key="$signer_key;serial=$token_serial"
  for file in "${image_files[@]}"; do
    target="$token_directory/signed$file"
    mkdir --parents "$(dirname "$target")"
    OPENSSL_CONF="$token_directory/openssl.cnf" \
      osslsigncode sign -key "$token_key" -certs "$token_directory/certificate.pem" \
      -in "$file" -out "$target" > /dev/null || return 1
  done
  mv "$token_directory/signed" "$worker_directory/signed"
}
card_worker() {
  card_machine="$1"
  worker_module="$2"
  agent_socket="$3"
  if [ -n "$4" ]; then
    export P11_KIT_SERVER_ADDRESS="$4"
  fi
  worker_directory="$signature_directory/card.$card_machine"
  install --directory --mode 0700 "$worker_directory"
  token_lines=$(card_tokens "$worker_module")
  while read -r token_serial token_label; do
    if [ -z "$token_serial" ]; then
      continue
    fi
    if token_signature "$token_serial" "$token_label"; then
      return 0
    fi
    echo "yubikey: the card $token_serial in $card_machine did not sign" >&2
  done <<< "$token_lines"
  return 1
}
runtime_directory="/run/user/${SUDO_UID-0}"
worker_pids=()
worker_machines=()
local_agent="${CARD_AGENT_SOCKET:-$runtime_directory/gnupg/S.gpg-agent}"
card_release "$runtime_directory/gnupg/S.gpg-agent"
if [ "$local_agent" != "$runtime_directory/gnupg/S.gpg-agent" ]; then
  card_release "$local_agent"
fi
if card_presence "$CARD_MODULE"; then
  card_worker "$HOSTNAME" "$CARD_MODULE" "$local_agent" "" &
  worker_pids+=("$!")
  worker_machines+=("$HOSTNAME")
fi
for card_socket in "$runtime_directory"/p11-kit-remote/*/pkcs11; do
  card_address="unix:path=$card_socket"
  if [ ! -S "$card_socket" ]; then
    continue
  fi
  machine_directory="${card_socket%/pkcs11}"
  card_machine="${machine_directory##*/}"
  agent_socket="$runtime_directory/gnupg-remote/$card_machine/S.gpg-agent"
  card_release "$agent_socket"
  if ! P11_KIT_SERVER_ADDRESS="$card_address" card_presence "$CARD_CLIENT_MODULE"; then
    continue
  fi
  card_worker "$card_machine" "$CARD_CLIENT_MODULE" "$agent_socket" "$card_address" &
  worker_pids+=("$!")
  worker_machines+=("$card_machine")
done
if [ "${#worker_pids[@]}" -eq 0 ]; then
  echo "error: yubikey: no card is reachable through PKCS#11, plugged in or forwarded" >&2
  exit 1
fi
echo "yubikey: the cards in ${worker_machines[*]} race to sign" >&2
card_winner=""
while [ -z "$card_winner" ]; do
  if [ "${#worker_pids[@]}" -eq 0 ]; then
    echo "error: yubikey: no card signed the programs of EFI" >&2
    exit 1
  fi
  finished_pid=""
  if wait -n -p finished_pid "${worker_pids[@]}"; then
    finished_status=0
  else
    finished_status=$?
  fi
  remaining_pids=()
  remaining_machines=()
  for position in "${!worker_pids[@]}"; do
    if [ "${worker_pids[$position]}" = "$finished_pid" ]; then
      if [ "$finished_status" -eq 0 ]; then
        card_winner="${worker_machines[$position]}"
      fi
    else
      remaining_pids+=("${worker_pids[$position]}")
      remaining_machines+=("${worker_machines[$position]}")
    fi
  done
  worker_pids=("${remaining_pids[@]}")
  worker_machines=("${remaining_machines[@]}")
done
for worker_pid in "${worker_pids[@]}"; do
  disown "$worker_pid"
  stop_tree "$worker_pid"
done
for file in "${image_files[@]}"; do
  cp "$signature_directory/card.$card_winner/signed$file" "$file.signed"
  chmod --reference="$file" "$file.signed"
  mv "$file.signed" "$file"
done
echo "yubikey: the card in $card_winner signed the programs of EFI" >&2
