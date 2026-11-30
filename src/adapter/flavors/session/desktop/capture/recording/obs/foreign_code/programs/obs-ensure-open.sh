CONFIG_PATH="$HOME/.config/obs-studio/plugin_config/obs-websocket/config.json"

if pgrep -x '.obs-wrapped' > /dev/null 2>&1; then
  if [[ -f "$CONFIG_PATH" ]]; then
    OBS_WEBSOCKET_PORT="$(jq -r '.server_port // empty' "$CONFIG_PATH")"
    OBS_WEBSOCKET_PASSWORD="$(jq -r '.server_password // empty' "$CONFIG_PATH")"
    if [[ -n "$OBS_WEBSOCKET_PORT" && -n "$OBS_WEBSOCKET_PASSWORD" ]]; then
      export OBS_WEBSOCKET_URL="obsws://localhost:$OBS_WEBSOCKET_PORT/$OBS_WEBSOCKET_PASSWORD"
      if ! obs-cmd recording status-active >/dev/null 2>&1; then
        obs-cmd recording start 2>/dev/null || true
      fi
      if ! obs-cmd replay status 2>/dev/null | grep -q 'Replay Buffer is running'; then
        obs-cmd replay start 2>/dev/null || true
      fi
    fi
  fi
else
  exec @obs_launch@ --startrecording --startreplaybuffer
fi
