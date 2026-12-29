if [ ! -s "$OMISSION_FILE" ]; then
  exit 0
fi
text=$(grep --invert-match '^pool-cover ' "$OMISSION_FILE" | sort --unique)
for _ in $(seq 300); do
  if notify-send --urgency critical --app-name CymenixOS \
    "This start is incomplete" "$text" 2> /dev/null; then
    exit 0
  fi
  sleep 1
done
echo "error: start-report: no notification service within 300 seconds: $text" >&2
exit 1
