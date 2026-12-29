location="$1"
shift
uptime_reading() {
  local uptime
  read -r uptime _ < /proc/uptime
  printf '%s' "$((10#${uptime//[!0-9]/} * 10))"
}
start_time=$(uptime_reading)
while true; do
  absent_devices=()
  for device in "$@"; do
    if [ ! -e "$device" ]; then
      absent_devices+=("$device")
    fi
  done
  if [ "${#absent_devices[@]}" -eq 0 ]; then
    exit 0
  fi
  if [ "$(($(uptime_reading) - start_time))" -ge "$TIME_BOUND" ]; then
    break
  fi
  sleep "$INTERVAL"
done
if [ "${#absent_devices[@]}" -eq "$#" ]; then
  echo "error: storage: every copy of $location is absent: ${absent_devices[*]}" >&2
  exit 1
fi
report="$location starts without the copy on ${absent_devices[*]}"
echo "storage: $report" >&2
echo "$report" >> "$OMISSION_FILE"
