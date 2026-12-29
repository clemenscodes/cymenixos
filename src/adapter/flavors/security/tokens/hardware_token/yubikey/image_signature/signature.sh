program_name=yubikey
pin_title="PIV PIN"
signer_key=""
variable_name=""
update_time=""
certificate_files=()
while [ "$#" -gt 0 ]; do
  case "$1" in
    --key)
      signer_key="$2"
      shift 2
      ;;
    --variable)
      variable_name="$2"
      shift 2
      ;;
    --time)
      update_time="$2"
      shift 2
      ;;
    --certificate)
      certificate_files+=("$2")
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
account_identifier="${SUDO_UID-$(id -u)}"
account_group="${SUDO_GID-$(id -g)}"
group_options=()
if [ "$(id -u)" -eq 0 ]; then
  group_options=(--regid="$account_group" --clear-groups)
fi
runtime_directory="${CARD_RUNTIME_DIRECTORY:-/run/user/$account_identifier}"
purpose_text="sign the start of $HOSTNAME"
if [ -n "$variable_name" ]; then
  if [ -z "$update_time" ]; then
    echo "error: yubikey: no time for the update of $variable_name" >&2
    exit 1
  fi
  purpose_text="sign the update of the Secure Boot key $variable_name, which happens once"
fi
touch_text="After that, touch the card."
if [ "${#image_files[@]}" -gt 1 ]; then
  touch_text="After that, touch the card whenever it blinks, ${#image_files[@]} times in all."
fi
touch_seconds=8
file_kind=program
if [ -n "$variable_name" ]; then
  file_kind=update
fi
prepare_race
chown "$account_identifier:$account_group" "$window_registry"
declare -A identity_titles=()
declare -A token_identities=()
declare -A machine_tokens=()
declare -A machine_readers=()
key_serials=()
certificate_identity() {
  openssl x509 -in "$1" -outform DER | sha256sum | cut --delimiter ' ' --fields 1
}
add_identity() {
  if [ -z "${identity_titles[$1]-}" ]; then
    subject_text=$(openssl x509 -in "$2" -noout -subject -nameopt multiline)
    identity_titles[$1]=$(sed --quiet 's/^ *commonName *= //p' <<< "$subject_text")
    key_serials+=("$1")
  fi
}
for certificate_file in "${certificate_files[@]}"; do
  add_identity "$(certificate_identity "$certificate_file")" "$certificate_file"
done
machine_names=(local)
for card_directory in "$runtime_directory"/p11-kit-remote/*/; do
  if [ -d "$card_directory" ]; then
    machine_names+=("$(basename "$card_directory")")
  fi
done
card_title() {
  title_text="${identity_titles[$1]}"
  for title_machine in "${machine_names[@]}"; do
    if [ "${card_serials[$title_machine]-}" = "$1" ]; then
      title_text+=" (${machine_tokens[$title_machine]})"
    fi
  done
  printf '%s' "$title_text"
}
select_module() {
  if [ "$1" = local ]; then
    card_module="$CARD_MODULE"
  else
    card_module="$CARD_CLIENT_MODULE"
    export P11_KIT_SERVER_ADDRESS="unix:path=$runtime_directory/p11-kit-remote/$1/pkcs11"
  fi
}
ask_module() {
  (
    select_module "$1"
    shift
    exec timeout 5 pkcs11-tool --module "$card_module" "$@" < /dev/null 2>&1
  )
}
ask_account() {
  if [ "$1" = local ]; then
    agent_socket="${CARD_AGENT_SOCKET:-$runtime_directory/gnupg/S.gpg-agent}"
  else
    agent_socket="$runtime_directory/gnupg-remote/$1/S.gpg-agent"
  fi
  shift
  exec setpriv --reuid="$account_identifier" "${group_options[@]}" \
    gpg-connect-agent --no-autostart --raw-socket "$agent_socket" "$@" /bye < /dev/null
}
ask_window() {
  ask_account "$@"
}
occupied_presence() {
  if ! agent_reply=$( (ask_account "$1" "GETINFO scd_running") 2>&1) ||
    [[ "$agent_reply" != *OK* ]]; then
    return 1
  fi
  agent_reply=$( (ask_account "$1" "SCD GETINFO card_list") 2>&1) || return 1
  while read -r reply_mark reply_kind card_identifier; do
    if [ "$reply_mark $reply_kind" != "S SERIALNO" ]; then
      continue
    fi
    occupied_serial="${card_identifier:20:8}"
    occupied_identity="${token_identities[$occupied_serial]-}"
    if [[ "$token_text" == *"#$occupied_serial"* ]]; then
      continue
    fi
    if [ -z "$occupied_identity" ] || [ -n "${identity_titles[$occupied_identity]-}" ]; then
      return 0
    fi
  done <<< "$agent_reply"
  return 1
}
list_tokens() {
  token_status=0
  if token_text=$(ask_module "$1" --list-token-slots); then
    token_status=0
  else
    token_status=$?
  fi
  if [ "$token_status" -ne 0 ] && [[ "$token_text" == *"No slots."* ]]; then
    token_status=0
  fi
}
token_lines() {
  awk '
    /^Slot / { reader = $0; sub(/^Slot [0-9]+ \([^)]*\): /, "", reader) }
    /token label/ { label = $0; sub(/^[^:]*: */, "", label) }
    /serial num/ { if (label ~ /YubiKey/) print $NF "\t" reader "\t" label; label = "" }
  ' <<< "$1"
}
read_identity() {
  certificate_name="$work_directory/certificate.$2"
  if ! ask_module "$1" --token-label "$3" --read-object --type cert --id "$key_identifier" \
    --output-file "$certificate_name.der" > /dev/null; then
    return 0
  fi
  openssl x509 -inform DER -in "$certificate_name.der" -out "$certificate_name.pem"
  token_identities[$2]=$(certificate_identity "$certificate_name.pem")
  if [ "${#certificate_files[@]}" -eq 0 ]; then
    add_identity "${token_identities[$2]}" "$certificate_name.pem"
  fi
}
read_card() {
  if [ -n "${signer_processes[$1]-}" ]; then
    return 0
  fi
  if ! agent_reply=$( (ask_account "$1" "GETINFO version") 2>&1) ||
    [[ "$agent_reply" != *"D "* ]]; then
    unset "card_serials[$1]"
    return 0
  fi
  if [ "$1" != local ] && ! [ -S "$runtime_directory/p11-kit-remote/$1/pkcs11" ]; then
    unset "card_serials[$1]"
    return 0
  fi
  list_tokens "$1"
  if [ "$token_status" -eq 0 ] && occupied_presence "$1"; then
    if ! agent_reply=$( (ask_account "$1" "SCD KILLSCD") 2>&1); then
      echo "yubikey: the agent of $(machine_title "$1") retained its card: $agent_reply" >&2
    fi
    list_tokens "$1"
  fi
  if [ "$token_status" -eq 124 ]; then
    return 0
  fi
  if [ "$token_status" -ne 0 ]; then
    unset "card_serials[$1]"
    return 0
  fi
  card_serials[$1]=""
  plugged_serials[$1]=""
  while IFS=$'\t' read -r token_serial token_reader token_label; do
    if [ -z "$token_serial" ]; then
      continue
    fi
    if [ -z "${token_identities[$token_serial]-}" ]; then
      read_identity "$1" "$token_serial" "$token_label"
    fi
    token_identity="${token_identities[$token_serial]-}"
    if [ -z "$token_identity" ] || [ -z "${identity_titles[$token_identity]-}" ]; then
      continue
    fi
    plugged_serials[$1]+=" $token_identity"
    if [ -z "${card_serials[$1]}" ] && [ -z "${failed_serials[$token_identity]-}" ]; then
      card_serials[$1]="$token_identity"
      machine_tokens[$1]="$token_serial"
      machine_readers[$1]="$token_reader"
    fi
  done < <(token_lines "$token_text")
}
sign_program() {
  osslsigncode sign -key "$signer_key;serial=$1" -certs "$certificate_file" \
    -in "$2" -out "$3" 3<<< "$signer_pin"
}
verify_program() {
  if ! [ -e "$2" ]; then
    return 1
  fi
  sbverify --cert "$certificate_file" "$2"
}
sign_update() {
  sign-efi-sig-list -t "$update_time" -o "$variable_name" "$2" "$signer_directory/bundle"
  openssl cms -sign -binary -noattr -md sha256 -signer "$certificate_file" \
    -inkey "$signer_key;serial=$1" -in "$signer_directory/bundle" -outform DER \
    -out "$signer_directory/message" 3<<< "$signer_pin"
}
verify_update() {
  if ! openssl cms -verify -binary -inform DER -in "$signer_directory/message" \
    -content "$signer_directory/bundle" -CAfile "$certificate_file" -purpose any -out /dev/null; then
    return 1
  fi
  content_header_bytes=19
  tail --bytes "+$((content_header_bytes + 1))" "$signer_directory/message" \
    > "$signer_directory/signature"
  sign-efi-sig-list -t "$update_time" -i "$signer_directory/signature" "$variable_name" "$1" "$2"
}
hidden_card() {
  if module_listing=$(timeout 5 pkcs11-tool --module "$card_module" --list-token-slots \
    < /dev/null 2>&1) && [[ "$module_listing" == *"#$1"* ]]; then
    return 1
  fi
  return 0
}
sign_images() {
  login_status=0
  if token-login "$card_module" "$1" 3<<< "$signer_pin" > "$signer_directory/tries"; then
    login_status=0
  else
    login_status=$?
  fi
  if [ "$login_status" -ne 0 ]; then
    return "$login_status"
  fi
  sed --expression "s|@module@|$card_module|" "$PROVIDER_TEMPLATE" > "$signer_directory/openssl.cnf"
  certificate_file="$work_directory/certificate.$1.pem"
  for image_file in "${image_files[@]}"; do
    signed_file="$signer_directory/signed$image_file"
    mkdir --parents "$(dirname "$signed_file")"
    start_seconds="$SECONDS"
    signing_status=0
    if OPENSSL_CONF="$signer_directory/openssl.cnf" "sign_$file_kind" "$1" "$image_file" \
      "$signed_file"; then
      signing_status=0
    else
      signing_status=$?
    fi
    if "verify_$file_kind" "$image_file" "$signed_file"; then
      continue
    fi
    echo "error: yubikey: the signature of $image_file ended with $signing_status"
    if [ "$((SECONDS - start_seconds))" -ge "$touch_seconds" ]; then
      return 5
    fi
    if hidden_card "$1"; then
      return 6
    fi
    return 1
  done
}
start_signer() {
  signer_serials[$1]="${card_serials[$1]}"
  signer_pin="${card_pins[${card_serials[$1]}]}"
  signer_directory="$work_directory/signer.$1"
  rm --recursive --force "$signer_directory"
  mkdir "$signer_directory"
  (
    trap - EXIT
    select_module "$1"
    sign_images "${machine_tokens[$1]}"
  ) > "$work_directory/$1.report" 2>&1 &
  signer_processes[$1]=$!
}
read_tries() {
  tries_text=""
  if [ "$1" = local ]; then
    if status_text=$(timeout 5 yubico-piv-tool --reader="${machine_readers[$1]}" \
      --action=status 2> /dev/null); then
      tries_text=$(sed --quiet 's/^PIN tries left:[[:space:]]*//p' <<< "$status_text")
    fi
  fi
  if [ -z "$tries_text" ] && grep --quiet final "$work_directory/signer.$1/tries"; then
    tries_text=1
  fi
}
judge_signer() {
  case "$2" in
    0) signer_outcome=signed ;;
    3)
      signer_outcome=wrong_pin
      read_tries "$1"
      wrong_pin_text="Wrong PIN. Each wrong PIN costs the card a try."
      if [ -n "$tries_text" ]; then
        wrong_pin_text="Wrong PIN. Tries that remain: $tries_text."
      fi
      ;;
    4) echo "error: yubikey: the PIN of the card in $(machine_title "$1") is locked" >&2 ;;
    5) signer_outcome=untouched ;;
    6) signer_outcome=hidden ;;
  esac
}
report_signer() {
  cat "$work_directory/$1.report" >&2
}
deliver_signature() {
  for image_file in "${image_files[@]}"; do
    cp "$work_directory/signer.$1/signed$image_file" "$image_file.signed"
    chmod --reference="$image_file" "$image_file.signed"
    mv "$image_file.signed" "$image_file"
  done
  echo "yubikey: the card ${machine_tokens[$1]} in $(machine_title "$1") signed" >&2
}
race_windows
