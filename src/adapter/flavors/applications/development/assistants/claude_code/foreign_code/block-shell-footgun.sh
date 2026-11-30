cmd="$(jq -r '.tool_input.command // empty' 2>/dev/null || true)"
[ -n "$cmd" ] || exit 0

reason=""
if printf '%s' "$cmd" | grep -qE '(^|[^[:alnum:]_])(pgrep|pkill)[[:space:]]+(-[[:alnum:]]*f|--full)'; then
  reason="pgrep/pkill with -f/--full matches the agent's own shell and kills it (or the wrong process)"
elif printf '%s' "$cmd" | grep -qE '(^|[^[:alnum:]_])(until|while)([[:space:]]|$)' \
  && printf '%s' "$cmd" | grep -qE '(^|[^[:alnum:]_])(pgrep|pkill)([[:space:]]|$)'; then
  reason="busy-wait loop on pgrep/pkill becomes an endless loop"
fi

[ -n "$reason" ] || exit 0

{
  echo "DENIED: $reason."
  echo "To wait on a background job, start it with run_in_background and wait for"
  echo "the task notification - do not poll with pgrep/pkill. Never address a"
  echo "process by its full command line (-f/--full); use exact PIDs or the task"
  echo "mechanism."
} >&2
exit 2
