pool="$1"
pool_program="$2"
root="$3"
shift 3
cover_presence() {
  local source
  source=$(findmnt --noheadings --first-only --output SOURCE --target "$1") || return 1
  [ "${source#"$SOURCE_PREFIX"}" != "$source" ]
}
if cover_presence "$root$1"; then
  exit 0
fi
if "$pool_program"; then
  exit 0
fi
for mount_point in "$@"; do
  if mountpoint --quiet "$root$mount_point"; then
    continue
  fi
  mkdir --parents "$root$mount_point"
  mount --types tmpfs --options ro,size=4k,mode=0555 "$SOURCE_PREFIX$pool" "$root$mount_point"
  report="the pool $pool is absent, $mount_point is empty and read-only in this start"
  echo "storage: $report" >&2
  echo "$report" >> "$OMISSION_FILE"
done
exit 1
