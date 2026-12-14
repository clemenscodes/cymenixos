if [ "${#arrival_programs[@]}" -eq 0 ]; then
  exec sleep infinity
fi
token_interfaces() {
  for interface_path in /sys/bus/usb/devices/*:*; do
    if [ "$(cat "$interface_path/bInterfaceClass")" = 0b ]; then
      printf '%s\n' "${interface_path##*/}"
    fi
  done
}
arrival_programs_run() {
  program_status=0
  for arrival_program in "${arrival_programs[@]}"; do
    if ! "$arrival_program"; then
      program_status=1
    fi
  done
  return "$program_status"
}
known_tokens=""
arrival_attempts=0
while true; do
  present_tokens=$(token_interfaces)
  if [ "$present_tokens" != "$known_tokens" ]; then
    arrival_attempts=$((arrival_attempts + 1))
    if [ -z "$present_tokens" ] || arrival_programs_run ||
      [ "$arrival_attempts" -ge 5 ]; then
      known_tokens=$present_tokens
      arrival_attempts=0
    fi
  fi
  sleep 2
done
