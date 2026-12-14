export PKCS11_MODULE="$CARD_MODULE"
export PKCS11_CLIENT_MODULE="$CARD_CLIENT_MODULE"
if [ "${1:-}" != "--start" ]; then
  exec cymenixos card decryption "$@"
fi
shift
runtime_directory=/run/cymenixos/token_decryption
server_identifier=""
finish() {
  if [ -n "$server_identifier" ]; then
    if [ -d "/proc/$server_identifier" ]; then
      kill "$server_identifier"
    fi
    server_status=0
    wait "$server_identifier" || server_status=$?
    case "$server_status" in
    0 | 143) ;;
    *) echo "error: token-decryption: card server ended with status $server_status" >&2 ;;
    esac
  fi
  rm --recursive --force "$runtime_directory"
}
trap finish EXIT
(umask 0022 && mkdir --parents "$(dirname "$runtime_directory")")
mkdir --parents "$runtime_directory"
chmod 0700 "$runtime_directory"
XDG_RUNTIME_DIR="$runtime_directory"
CARD_LOCAL_PINENTRY="$CONSOLE_PINENTRY"
export XDG_RUNTIME_DIR CARD_LOCAL_PINENTRY
if [ -n "$CARD_SERVER" ]; then
  "$CARD_SERVER" &
  server_identifier=$!
fi
echo "yubikey: plug in a YubiKey of the owner and type its PIV PIN, not its FIDO2 PIN" >&2
cymenixos card decryption "$@"
