secrets_directory=/run/secrets
generation_directory=/run/cymenixos/secret_generations
owner=""
generation=""
secret_paths=()
private_directories=()
while [ "$#" -gt 0 ]; do
  case "$1" in
  --owner)
    owner=$2
    shift 2
    ;;
  --generation)
    generation=$2
    shift 2
    ;;
  --secret)
    secret_paths+=("$2")
    shift 2
    ;;
  --private)
    private_directories+=("$2")
    shift 2
    ;;
  *)
    echo "secret_publication: the argument $1 names nothing" >&2
    exit 2
    ;;
  esac
done
owner_directory="$generation_directory/$owner"
current_link="$owner_directory/current"
manifest="$owner_directory/paths"
if [ -L "$secrets_directory" ]; then
  rm --force "$secrets_directory"
fi
(umask 0022 && mkdir --parents "$secrets_directory")
chmod 0751 "$secrets_directory"
for earlier in "$generation_directory"/generation.*; do
  if [ -e "$earlier" ]; then
    rm --recursive --force "$earlier"
  fi
done
for private_directory in "${private_directories[@]}"; do
  chmod 0711 "$generation/$private_directory"
  (umask 0022 && mkdir --parents "$secrets_directory/$private_directory")
  chmod 0700 "$secrets_directory/$private_directory"
done
ln --symbolic --force --no-dereference "$generation" "$current_link.next"
mv --force --no-target-directory "$current_link.next" "$current_link"
declare -A published_paths
for secret_path in "${secret_paths[@]}"; do
  published_paths[$secret_path]=1
  link="$secrets_directory/$secret_path"
  target="$current_link/$secret_path"
  if [ -L "$link" ]; then
    link_target=$(readlink "$link")
    if [ "$link_target" = "$target" ]; then
      continue
    fi
    case "$link_target" in
    "$owner_directory"/*) ;;
    "$generation_directory"/*)
      echo "secret_publication: $link belongs to another adapter of the secrets," \
        "$link_target; two adapters name one secret" >&2
      exit 1
      ;;
    esac
  fi
  (umask 0022 && mkdir --parents "$(dirname "$link")")
  rm --recursive --force "$link.next"
  ln --symbolic --no-dereference "$target" "$link.next"
  mv --force --no-target-directory "$link.next" "$link"
done
if [ -f "$manifest" ]; then
  while IFS= read -r earlier_path; do
    if [ -n "${published_paths[$earlier_path]:-}" ]; then
      continue
    fi
    link="$secrets_directory/$earlier_path"
    if [ -L "$link" ] && [ "$(readlink "$link")" = "$current_link/$earlier_path" ]; then
      rm --force "$link"
    fi
  done < "$manifest"
fi
printf '%s\n' "${secret_paths[@]}" > "$manifest.next"
mv --force "$manifest.next" "$manifest"
for previous in "$owner_directory"/generation.*; do
  if [ "$previous" != "$generation" ]; then
    rm --recursive --force "$previous"
  fi
done
echo "secret_publication: ${#secret_paths[@]} secrets of $owner published below $secrets_directory"
