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
program_name=gpg-signature
pin_title="OpenPGP user PIN"
purpose_text="sign a commit of $HOSTNAME"
touch_text="After that, touch the card."
declare -A joined_agents=()
key_serials=()
machine_names=(local "${agent_names[@]}")
card_title() {
  printf '%s' "${1:20:8}"
}
ask_window() {
  select_agent "$1"
  shift
  exec gpg-connect-agent --no-autostart "$@" /bye < /dev/null
}
judge_signer() {
  if [ "$2" -eq 0 ]; then
    signer_outcome=signed
    return 0
  fi
  failure_code=0
  while read -r line_mark line_kind line_step line_code _; do
    if [ "$line_mark $line_kind $line_step" = "[GNUPG:] FAILURE sign" ]; then
      failure_code=$((line_code % 65536))
    fi
  done < "$work_directory/$1.err"
  case "$failure_code" in
    62) signer_outcome=untouched ;;
    87) signer_outcome=wrong_pin ;;
  esac
}
deliver_signature() {
  cat "$work_directory/$1.out"
  cat "$work_directory/$1.err" >&2
}
report_signer() {
  cat "$work_directory/$1.err" >&2
}
prepare_race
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
  plugged_serials[$1]=""
  for key_serial in "${key_serials[@]}"; do
    if [[ "$card_reply" == *"S SERIALNO $key_serial"* ]]; then
      plugged_serials[$1]+=" $key_serial"
    fi
    if [ -z "${failed_serials[$key_serial]-}" ] && [ -z "${card_serials[$1]}" ] &&
      [[ "$card_reply" == *"S SERIALNO $key_serial"* ]]; then
      card_serials[$1]="$key_serial"
    fi
  done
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
read_key_serials
if [ "${#key_serials[@]}" -eq 0 ]; then
  gpg "${gpg_arguments[@]}" < "$work_directory/payload"
  exit 0
fi
gpg --export "$signing_key" > "$work_directory/key"
race_windows
