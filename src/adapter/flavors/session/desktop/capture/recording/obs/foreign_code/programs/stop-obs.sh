stop_obs() {
  local pid
  pid="$(pgrep -x '.obs-wrapped' | head -n 1)" || return 0
  [ -n "$pid" ] || return 0
  kill -INT "$pid" 2>/dev/null || return 0
  if ! timeout @patience@ tail --pid="$pid" -f /dev/null; then
    echo "error: ${0##*/}: obs still running after @patience@s" >&2
    return 1
  fi
}
