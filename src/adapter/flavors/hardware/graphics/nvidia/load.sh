query_fields="name,driver_version,utilization.gpu,memory.used,memory.total"
query_fields="$query_fields,temperature.gpu,power.draw,fan.speed,clocks.gr,clocks.mem"
if ! readings=$(nvidia-smi --id=0 --query-gpu="$query_fields" --format=csv,noheader,nounits); then
  jq --compact-output --null-input \
    '{"text": "GPU N/A", "tooltip": "nvidia-smi unavailable", "class": "normal"}'
  exit 0
fi
readings="${readings//, /,}"
IFS=',' read -r name driver utilization memory_used memory_total temperature power fan \
  graphics_clock memory_clock <<< "$readings"
memory_percent=$((memory_used * 100 / memory_total))
power_watts=$(printf '%.0f' "$power")
text="GPU ${utilization}% · ${temperature}°C"
tooltip=$(
  printf '%s\nDriver %s\n\n' "$name" "$driver"
  printf 'Utilization: %s%%\nVRAM:        %s / %s MiB  (%s%%)\n' \
    "$utilization" "$memory_used" "$memory_total" "$memory_percent"
  printf 'Temperature: %s°C\nPower:       %s W\nFan:         %s%%\n' \
    "$temperature" "$power_watts" "$fan"
  printf 'GPU clock:   %s MHz\nMem clock:   %s MHz' "$graphics_clock" "$memory_clock"
)
if [ "$utilization" -ge 80 ] || [ "$temperature" -ge 85 ]; then
  class="critical"
elif [ "$utilization" -ge 50 ] || [ "$temperature" -ge 70 ]; then
  class="warning"
else
  class="normal"
fi
jq --compact-output --null-input \
  --arg text "$text" \
  --arg tooltip "$tooltip" \
  --arg class "$class" \
  '{"text": $text, "tooltip": $tooltip, "class": $class}'
