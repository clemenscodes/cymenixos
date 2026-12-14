key_directory=/run/cymenixos/secrets
generation_directory=/run/cymenixos/secret_generations
secret_sealings=()
secret_documents=()
secret_paths=()
secret_modes=()
private_directories=()
while [ "$#" -gt 0 ]; do
  case "$1" in
  --secret)
    secret_sealings+=("$2")
    secret_documents+=("$3")
    secret_paths+=("$4")
    secret_modes+=("$5")
    shift 5
    ;;
  --private)
    private_directories+=("$2")
    shift 2
    ;;
  *)
    echo "place_secrets: the argument $1 names nothing" >&2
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
(umask 0022 && mkdir --parents "$generation_directory/$SECRET_OWNER")
generation=$(mktemp --directory "$generation_directory/$SECRET_OWNER/generation.XXXXXX")
chmod 0751 "$generation"
keyring_secret() {
  local sealing=$1
  local destination=$2
  local key_identifier description
  if [ -z "$KEYRING_PREFIX" ]; then
    return 1
  fi
  for key_identifier in $(keyctl rlist @u); do
    description=$(keyctl rdescribe "$key_identifier") || continue
    if [ "${description##*;}" = "$KEYRING_PREFIX$sealing" ]; then
      if keyctl pipe "$key_identifier" | basenc --base16 --decode > "$destination"; then
        if ! keyctl unlink "$key_identifier" @u > /dev/null; then
          echo "error: place_secrets: the key of $sealing stays in the keyring" >&2
        fi
        return 0
      fi
      rm --force "$destination"
      return 1
    fi
  done
  return 1
}
pending_documents=()
pending_outputs=()
arrivals=0
for index in "${!secret_paths[@]}"; do
  destination="$generation/${secret_paths[$index]}"
  (umask 0022 && mkdir --parents "$(dirname "$destination")")
  if (umask 0277 && keyring_secret "${secret_sealings[$index]}" "$destination"); then
    arrivals=$((arrivals + 1))
    continue
  fi
  pending_documents+=("${secret_documents[$index]}")
  pending_outputs+=(--output "$destination")
done
if [ "$arrivals" -gt 0 ]; then
  echo "place_secrets: $arrivals secrets arrived with the unlock of this start"
fi
start_arguments=()
if [ "$PPID" -eq 1 ]; then
  start_arguments=(--start)
fi
if [ "${#pending_documents[@]}" -gt 0 ]; then
  if ! (umask 0277 && "$DECRYPTION_PROGRAM" "${start_arguments[@]}" \
    "${pending_documents[@]}" "${pending_outputs[@]}"); then
    echo "place_secrets: the decryption of the machine opened none of the secrets" >&2
    exit 1
  fi
  echo "place_secrets: the decryption of the machine opened ${#pending_documents[@]} secrets"
fi
for index in "${!secret_paths[@]}"; do
  chmod "${secret_modes[$index]}" "$generation/${secret_paths[$index]}"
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
