CONFIG_PATH="$HOME/.config/obs-studio/plugin_config/obs-websocket/config.json"
if [[ ! -f "$CONFIG_PATH" ]]; then
  echo "error: ${0##*/}: no websocket configuration $CONFIG_PATH" >&2
  exit 1
fi
OBS_WEBSOCKET_PORT="$(jq -r '.server_port // empty' "$CONFIG_PATH")"
OBS_WEBSOCKET_PASSWORD="$(jq -r '.server_password // empty' "$CONFIG_PATH")"
if [[ -z "$OBS_WEBSOCKET_PORT" || -z "$OBS_WEBSOCKET_PASSWORD" ]]; then
  echo "error: ${0##*/}: no port or password in $CONFIG_PATH" >&2
  exit 1
fi
OBS_WEBSOCKET_URL="obsws://localhost:$OBS_WEBSOCKET_PORT/$OBS_WEBSOCKET_PASSWORD"
export OBS_WEBSOCKET_URL
