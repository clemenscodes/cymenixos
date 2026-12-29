set -o errexit -o nounset -o pipefail
charge_program="$1"
failure_count=0
add_slot() {
  slot="$system_files/bus/acpi/devices/PNP0C0A:$1"
  mkdir --parents "$slot"
  printf '%s\n' "$2" > "$slot/status"
}
add_battery() {
  battery="$system_files/class/power_supply/$1"
  mkdir --parents "$battery"
}
add_thresholds() {
  printf '0\n' > "$battery/charge_control_start_threshold"
  printf '100\n' > "$battery/charge_control_end_threshold"
}
battery_charges() {
  local directory charges=""
  for directory in "$system_files"/class/power_supply/BAT*; do
    if [ -e "$directory/charge_control_end_threshold" ]; then
      charges+="$(cat "$directory/charge_control_start_threshold")"
      charges+="-$(cat "$directory/charge_control_end_threshold") "
    fi
  done
  printf '%s' "${charges% }"
}
check_charge() {
  local name="$1" expectation="$2" outcome=success
  "$charge_program" 75 80 "$system_files" || outcome=failure
  outcome="$outcome $(battery_charges)"
  if [ "${outcome% }" != "$expectation" ]; then
    echo "error: battery_charge: $name: ${outcome% } instead of $expectation" >&2
    failure_count=$((failure_count + 1))
  fi
}
start_case() {
  system_files="$PWD/$1"
  mkdir --parents "$system_files/class/power_supply/AC"
}
start_case empty_slots
add_slot 00 15
add_slot 01 15
check_charge empty_slots success
start_case unregistered_battery
add_slot 00 31
add_slot 01 15
check_charge unregistered_battery failure
start_case missing_thresholds
add_slot 00 31
add_battery BAT0
check_charge missing_thresholds failure
start_case removed_battery
add_slot 00 15
add_slot 01 31
add_battery BAT1
add_thresholds
check_charge removed_battery "success 75-80"
start_case two_batteries
add_slot 00 31
add_slot 01 31
add_battery BAT0
add_thresholds
add_battery BAT1
add_thresholds
check_charge two_batteries "success 75-80 75-80"
if [ "$failure_count" -gt 0 ]; then
  exit 1
fi
