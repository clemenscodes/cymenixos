key_directory=/run/cymenixos/secrets
generation_directory=/run/cymenixos/secret_generations
secret_documents=()
secret_paths=()
secret_modes=()
private_directories=()
while [ "$#" -gt 0 ]; do
  case "$1" in
  --secret)
    secret_documents+=("$2")
    secret_paths+=("$3")
    secret_modes+=("$4")
    shift 4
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
(umask 0022 && mkdir --parents "$generation_directory/$SECRET_OWNER")
generation=$(mktemp --directory "$generation_directory/$SECRET_OWNER/generation.XXXXXX")
chmod 0751 "$generation"
sealing_keys() {
  local key_identifier description name
  if [ -z "$KEYRING_PREFIX" ]; then
    return 0
  fi
  for key_identifier in $(keyctl rlist @u); do
    description=$(keyctl rdescribe "$key_identifier") || continue
    name="${description##*;}"
    case "${name#"$KEYRING_PREFIX"}" in
    [0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f])
      if [ "$name" != "${name#"$KEYRING_PREFIX"}" ]; then
        printf '%s\n' "$key_identifier"
      fi
      ;;
    esac
  done
}
sealed_secret() {
  local document=$1
  local destination=$2
  local key_identifier refusal=""
  for key_identifier in "${sealing_identifiers[@]}"; do
    if refusal=$(keyctl pipe "$key_identifier" | cymenixos card identity |
      age --decrypt --identity /dev/stdin --output "$destination" "$document" 2>&1); then
      return 0
    fi
  done
  rm --force "$destination"
  echo "secret_opening: the touch of the unlock opens not ${document##*-}: $refusal" >&2
  return 1
}
mapfile -t sealing_identifiers < <(sealing_keys)
pending_documents=()
pending_outputs=()
sealed_openings=0
for index in "${!secret_paths[@]}"; do
  destination="$generation/${secret_paths[$index]}"
  (umask 0022 && mkdir --parents "$(dirname "$destination")")
  if [ "${#sealing_identifiers[@]}" -gt 0 ] &&
    (umask 0277 && sealed_secret "${secret_documents[$index]}" "$destination"); then
    sealed_openings=$((sealed_openings + 1))
    continue
  fi
  pending_documents+=("${secret_documents[$index]}")
  pending_outputs+=(--output "$destination")
done
if [ "$sealed_openings" -gt 0 ]; then
  echo "secret_opening: the touch of the unlock opened $sealed_openings secrets"
fi
start_arguments=()
if [ "$PPID" -eq 1 ]; then
  start_arguments=(--start)
fi
if [ "${#pending_documents[@]}" -gt 0 ]; then
  if ! (umask 0277 && "$DECRYPTION_PROGRAM" "${start_arguments[@]}" \
    --purpose "the secrets of the machine" \
    "${pending_documents[@]}" "${pending_outputs[@]}"); then
    echo "secret_opening: the decryption of the machine opened none of the secrets" >&2
    exit 1
  fi
  echo "secret_opening: the decryption of the machine opened ${#pending_documents[@]} secrets"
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
