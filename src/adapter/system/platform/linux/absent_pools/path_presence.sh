name="$1"
shift
for path in "$@"; do
  probe="$path"
  until [ -e "$probe" ]; do
    probe="${probe%/*}"
    probe="${probe:-/}"
  done
  source=$(findmnt --noheadings --first-only --output SOURCE --target "$probe")
  if grep --quiet "^$SOURCE_PREFIX" <<< "$source"; then
    echo "error: $name does not start: $path is on the pool ${source#"$SOURCE_PREFIX"}, which is absent" >&2
    if [ -w "$OMISSION_FILE" ] || [ -w "$(dirname "$OMISSION_FILE")" ]; then
      echo "$name does not start: $path is on the pool ${source#"$SOURCE_PREFIX"}, which is absent" \
        >> "$OMISSION_FILE"
    fi
    if [ -n "${SERVICE_CONTROL:-}" ]; then
      "$SERVICE_CONTROL" down .
    fi
    exit 1
  fi
done
