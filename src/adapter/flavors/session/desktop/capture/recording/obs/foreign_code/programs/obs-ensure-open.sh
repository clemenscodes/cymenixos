CONFIG_PATH="$HOME/.config/obs-studio/plugin_config/obs-websocket/config.json"

if pgrep -x '.obs-wrapped' > /dev/null 2>&1; then
  if [[ -f "$CONFIG_PATH" ]]; then
    OBS_WEBSOCKET_PORT="$(jq -r '.server_port // empty' "$CONFIG_PATH")"
    OBS_WEBSOCKET_PASSWORD="$(jq -r '.server_password // empty' "$CONFIG_PATH")"
    if [[ -n "$OBS_WEBSOCKET_PORT" && -n "$OBS_WEBSOCKET_PASSWORD" ]]; then
      export OBS_WEBSOCKET_URL="obsws://localhost:$OBS_WEBSOCKET_PORT/$OBS_WEBSOCKET_PASSWORD"
@output_starts@    fi
  fi
else
  exec @obs_launch@
fi
