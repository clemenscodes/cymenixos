start_arguments=()
if [ "${1:-}" = "--start" ]; then
  start_arguments=(--start)
  shift
fi
identity_decryption() {
  [ -n "$IDENTITY_FILE" ] && cymenixos card decryption "$@" --identity "$IDENTITY_FILE"
}
token_decryption() {
  local program
  for program in "${token_programs[@]}"; do
    if "$program" "${start_arguments[@]}" "$@"; then
      return 0
    fi
  done
  return 1
}
decryption_attempt() {
  identity_decryption "$@" || token_decryption "$@"
}
if decryption_attempt "$@"; then
  exit 0
fi
if [ "${#start_arguments[@]}" -eq 0 ] || [ "${#token_programs[@]}" -eq 0 ]; then
  echo "secret_decryption: neither the identity nor a hardware token decrypted the files" >&2
  exit 1
fi
until decryption_attempt "$@"; do
  echo "secret_decryption: no hardware token decrypted the files: plug in a token of the" \
    "owner; it is asked again in 3 seconds" >&2
  sleep 3
done
