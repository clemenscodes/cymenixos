stop_obs() {
  local pid
  pid="$(pgrep -x '.obs-wrapped' | head -n 1)" || return 0
  [ -n "$pid" ] || return 0
  kill -INT "$pid" 2>/dev/null || return 0
  if ! timeout 30 tail --pid="$pid" -f /dev/null; then
    echo "OBS did not exit within 30 s; leaving it running" >&2
    return 1
  fi
}
