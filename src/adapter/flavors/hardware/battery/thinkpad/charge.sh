start="$1"
stop="$2"
system_files="$3"
battery_presence_bit=16
filled_slot_count=0
for slot in "$system_files"/bus/acpi/devices/PNP0C0A:*; do
  if [ ! -e "$slot" ]; then
    continue
  fi
  slot_status=$(cat "$slot/status")
  if [ $((slot_status & battery_presence_bit)) -ne 0 ]; then
    filled_slot_count=$((filled_slot_count + 1))
  fi
done
if [ "$filled_slot_count" -eq 0 ]; then
  printf 'battery-charge: every battery slot is empty\n'
  exit 0
fi
battery_count=0
for battery in "$system_files"/class/power_supply/BAT*; do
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
  printf 'error: battery-charge: no battery is registered yet\n' >&2
  exit 1
fi
