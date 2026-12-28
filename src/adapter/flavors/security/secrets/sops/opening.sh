key_directory=/run/cymenixos/secrets
generation_directory=/run/cymenixos/secret_generations
declare -A sealed_documents
sealings=()
secret_sealings=()
secret_names=()
secret_paths=()
secret_modes=()
private_directories=()
while [ "$#" -gt 0 ]; do
  case "$1" in
  --sealing)
    sealed_documents[$3]=$2
    sealings+=("$3")
    shift 3
    ;;
  --secret)
    secret_sealings+=("$2")
    secret_names+=("$3")
    secret_paths+=("$4")
    secret_modes+=("$5")
    shift 5
    ;;
  --private)
    private_directories+=("$2")
    shift 2
    ;;
  *)
    echo "secret_opening: the argument $1 names nothing" >&2
    exit 2
    ;;
  esac
done
finish() {
  rm --recursive --force "$key_directory"
}
trap finish EXIT
umask 0077
(umask 0022 && mkdir --parents "$generation_directory")
exec 9> "$generation_directory.lock"
flock 9
mkdir --parents "$key_directory"
keyring_key() {
  local sealing=$1
  local key_file=$2
  local key_identifier description
  if [ -z "$KEYRING_PREFIX" ]; then
    return 1
  fi
  for key_identifier in $(keyctl rlist @u); do
    description=$(keyctl rdescribe "$key_identifier") || continue
    if [ "${description##*;}" = "$KEYRING_PREFIX$sealing" ]; then
      if keyctl pipe "$key_identifier" | basenc --base16 --decode > "$key_file" \
        && [ "$(stat --format %s "$key_file")" -eq 32 ]; then
        if ! keyctl unlink "$key_identifier" @u > /dev/null; then
          echo "error: secret_opening: the key of $sealing stays in the keyring" >&2
        fi
        return 0
      fi
      rm --force "$key_file"
      return 1
    fi
  done
  return 1
}
pending_documents=()
pending_outputs=()
for sealing in "${sealings[@]}"; do
  key_file="$key_directory/$sealing.key"
  if keyring_key "$sealing" "$key_file"; then
    echo "secret_opening: the key of $sealing arrived with the unlock of this start"
    continue
  fi
  pending_documents+=("${sealed_documents[$sealing]}")
  pending_outputs+=(--output "$key_file")
done
start_arguments=()
if [ "$PPID" -eq 1 ]; then
  start_arguments=(--start)
fi
if [ "${#pending_documents[@]}" -gt 0 ]; then
  if ! "$DECRYPTION_PROGRAM" "${start_arguments[@]}" --purpose "the secrets of the machine" \
    "${pending_documents[@]}" "${pending_outputs[@]}"; then
    echo "secret_opening: the decryption of the machine opened none of the keys" >&2
    exit 1
  fi
  echo "secret_opening: the decryption of the machine opened ${#pending_documents[@]} keys"
fi
(umask 0022 && mkdir --parents "$generation_directory/$SECRET_OWNER")
generation=$(mktemp --directory "$generation_directory/$SECRET_OWNER/generation.XXXXXX")
chmod 0751 "$generation"
for index in "${!secret_names[@]}"; do
  destination="$generation/${secret_paths[$index]}"
  (umask 0022 && mkdir --parents "$(dirname "$destination")")
  (umask 0277 && cymenixos extract "${sealed_documents[${secret_sealings[$index]}]}" \
    "${secret_names[$index]}" \
    --key-file "$key_directory/${secret_sealings[$index]}.key" > "$destination")
  chmod "${secret_modes[$index]}" "$destination"
done
for private_directory in "${private_directories[@]}"; do
  mkdir --parents "$generation/$private_directory"
  chmod 0700 "$generation/$private_directory"
done
publication_arguments=(--owner "$SECRET_OWNER" --generation "$generation")
for secret_path in "${secret_paths[@]}"; do
  publication_arguments+=(--secret "$secret_path")
done
for private_directory in "${private_directories[@]}"; do
  publication_arguments+=(--private "$private_directory")
done
secret_publication "${publication_arguments[@]}"
