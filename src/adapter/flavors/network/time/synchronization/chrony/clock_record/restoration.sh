record="$1/time"
if [ ! -s "$record" ]; then
  exit 0
fi
recorded_time=$(cat "$record")
if [[ ! "$recorded_time" =~ ^[0-9]+$ ]]; then
  echo "clock-restoration: $record states no time: $recorded_time" >&2
  exit 0
fi
if [ "$(date +%s)" -lt "$recorded_time" ]; then
  date --set "@$((recorded_time + MARGIN_SECONDS))" > /dev/null
  echo "clock-restoration: the clock was behind its record and starts at $(date --utc)"
fi
