CONFIG_PATH="$HOME/.config/obs-studio/plugin_config/obs-websocket/config.json"
if [[ ! -f "$CONFIG_PATH" ]]; then
  echo "Error: OBS websocket config not found at $CONFIG_PATH" >&2
  exit 1
fi
OBS_WEBSOCKET_PORT="$(jq -r '.server_port // empty' "$CONFIG_PATH")"
OBS_WEBSOCKET_PASSWORD="$(jq -r '.server_password // empty' "$CONFIG_PATH")"
if [[ -z "$OBS_WEBSOCKET_PORT" || -z "$OBS_WEBSOCKET_PASSWORD" ]]; then
  echo "Error: Failed to read websocket config" >&2
  exit 1
fi
OBS_WEBSOCKET_URL="obsws://localhost:$OBS_WEBSOCKET_PORT/$OBS_WEBSOCKET_PASSWORD"
export OBS_WEBSOCKET_URL
