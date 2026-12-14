sinks=$(wpctl status | sed --quiet '/Sinks:/,/Sources:/p')
sink_identifier() {
  local pattern="$1"
  local line
  while IFS= read -r line; do
    if [[ "$line" == *"$pattern"* && "$line" =~ ([0-9]+)\. ]]; then
      printf '%s\n' "${BASH_REMATCH[1]}"
      return 0
    fi
  done <<<"$sinks"
  return 0
}
current_identifier=$(sink_identifier '*')
devices=(@devices@)
titles=(@titles@)
count=${#devices[@]}
next_index=0
for index in "${!devices[@]}"; do
  if [ "$(sink_identifier "${devices[$index]}")" = "$current_identifier" ]; then
    next_index=$(((index + 1) % count))
  fi
done
for ((offset = 0; offset < count; offset++)); do
  index=$(((next_index + offset) % count))
  sink=$(sink_identifier "${devices[$index]}")
  if [ -n "$sink" ]; then
    wpctl set-default "$sink"
    printf '%s\n' "${titles[$index]}"
    exit 0
  fi
done
echo "error: audio-output-switch: no output present" >&2
exit 1
