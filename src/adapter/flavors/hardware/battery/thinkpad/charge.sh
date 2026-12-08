recognition="$1"
start="$2"
stop="$3"
case "$recognition" in
  firmware) modprobe thinkpad_acpi ;;
  assertion) modprobe thinkpad_acpi force_load=1 ;;
esac
battery_count=0
for battery in /sys/class/power_supply/BAT*; do
  if [ ! -e "$battery" ]; then
    continue
  fi
  battery_count=$((battery_count + 1))
  start_file="$battery/charge_control_start_threshold"
  stop_file="$battery/charge_control_end_threshold"
  if [ ! -e "$stop_file" ]; then
    printf 'error: battery-charge: %s without thresholds\n' "${battery##*/}" >&2
    exit 1
  fi
  if [ "$(cat "$start_file")" = "$start" ] && [ "$(cat "$stop_file")" = "$stop" ]; then
    continue
  fi
  printf '0\n' > "$start_file"
  printf '%s\n' "$stop" > "$stop_file"
  printf '%s\n' "$start" > "$start_file"
  printf 'battery-charge: %s from %s%% to %s%%\n' "${battery##*/}" "$start" "$stop"
done
if [ "$battery_count" -eq 0 ]; then
  printf 'error: battery-charge: no battery\n' >&2
  exit 1
fi
