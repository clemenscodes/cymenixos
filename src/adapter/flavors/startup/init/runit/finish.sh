exit_status="$1"
ending_signal=$(($2 & 127))
termination_signal=15
service_state=$(cat supervise/stat)
if [ "$exit_status" -eq 0 ] ||
  [ "$ending_signal" -eq "$termination_signal" ] ||
  [[ "$service_state" == *", want "* ]]; then
  exit 0
fi
exec sleep "$RESTART_DELAY"
