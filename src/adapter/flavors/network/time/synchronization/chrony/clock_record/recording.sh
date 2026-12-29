record="$1/time"
while true; do
  date +%s > "$record.draft"
  sync "$record.draft"
  mv --force "$record.draft" "$record"
  sync "$1"
  sleep "$INTERVAL_SECONDS"
done
