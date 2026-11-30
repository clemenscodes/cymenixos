if [ -z "${HERDR_PANE_ID:-}" ]; then
  exit 0
fi
text="$("$LABEL_PROGRAM" "$@")"
if [ -z "$text" ]; then
  exit 0
fi
attempt=0
while [ "$attempt" -lt 50 ]; do
  pane="$(herdr pane get "$HERDR_PANE_ID")"
  agent_label="$(jq --raw-output '.result.pane.display_agent // ""' <<< "$pane")"
  if [ "$agent_label" = "$text" ]; then
    exit 0
  fi
  if [[ "$agent_label" == "$text "* ]]; then
    exit 0
  fi
  herdr pane report-metadata "$HERDR_PANE_ID" \
    --source "cymenixos-$LABEL_AGENT" \
    --agent "$LABEL_AGENT" \
    --display-agent "$text" > /dev/null
  attempt=$((attempt + 1))
  sleep 0.2
done
echo "the pane $HERDR_PANE_ID does not show the label $text of the agent $LABEL_AGENT." >&2
exit 1
