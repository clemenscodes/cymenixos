input=$(cat)
[ -n "${CLAUDE_CONFIG_DIR:-}" ] || exit 0
jq -r --arg account "$(basename "$CLAUDE_CONFIG_DIR")" --argjson now "$(date +%s)" '
  .rate_limits.seven_day // empty
  | "\($account) \(.used_percentage | round)% \((.resets_at - $now) / 3600 | ceil)h"
' <<< "$input" 2>/dev/null || true
