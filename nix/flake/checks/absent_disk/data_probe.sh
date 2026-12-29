root_view=/run/root_view
if ! mountpoint --quiet "$root_view"; then
  mkdir --parents "$root_view"
  mount --bind / "$root_view"
fi
omissions=/dev/step_omissions
disk_presence() {
  grep --quiet --text --fixed-strings "absent-disk-$1" /sys/block/sd*/device/vpd_pg80
}
if ! disk_presence start; then
  echo "data-probe: no serial of a disk is readable: $(ls /sys/block)"
  exit 1
fi
absence=0
for role in first second data archive; do
  if ! disk_presence "$role"; then
    absence=1
  fi
done
if [ "$absence" = 0 ] && [ -e "$omissions" ]; then
  echo "data-probe: a complete start recorded: $(cat "$omissions")"
  exit 1
fi
if [ "$absence" = 1 ] && [ ! -s "$omissions" ]; then
  echo "data-probe: the absence of a disk is not recorded"
  exit 1
fi
for role in data archive; do
  directory="/mnt/$role"
  record="$directory/record"
  history="/var/lib/record-$role"
  source=$(findmnt --noheadings --first-only --output SOURCE --target "$directory")
  if [ -d "$root_view$directory" ] && [ -n "$(ls --almost-all "$root_view$directory")" ]; then
    echo "data-probe: the root contains files of $directory"
    exit 1
  fi
  if disk_presence "$role"; then
    if [ "$source" = "absent-$role" ]; then
      echo "data-probe: $directory is covered although its disk is there"
      exit 1
    fi
    if [ -e "$history" ] && [ "$(cat "$record")" != "record $role" ]; then
      echo "data-probe: $record is lost"
      exit 1
    fi
    echo "record $role" > "$record"
    touch "$history"
    if [ ! -e "/run/reader-$role" ]; then
      echo "data-probe: the service that reads $directory did not start"
      exit 1
    fi
  else
    if ! grep --quiet "^the pool $role is absent, $directory is " "$omissions"; then
      echo "data-probe: the record of the start does not name the pool $role"
      exit 1
    fi
    if [ "$source" != "absent-$role" ]; then
      echo "data-probe: $directory is on $source without its disk"
      exit 1
    fi
    if touch "$directory/stray" 2> /dev/null; then
      echo "data-probe: $directory is writable without its disk"
      exit 1
    fi
    if [ -e "/run/reader-$role" ]; then
      echo "data-probe: the service that reads $directory started without its disk"
      exit 1
    fi
    service_status=$(sv status "${role}_reader")
    if [[ "$service_status" != down:* ]]; then
      echo "data-probe: the service that reads $directory is not down: $service_status"
      exit 1
    fi
  fi
done
sync
