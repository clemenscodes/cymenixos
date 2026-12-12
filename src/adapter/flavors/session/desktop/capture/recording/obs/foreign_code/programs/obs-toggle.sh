@stop_obs@
if pgrep -x '.obs-wrapped' > /dev/null 2>&1; then
  CONFIG_PATH="$HOME/.config/obs-studio/plugin_config/obs-websocket/config.json"
  if [[ -f "$CONFIG_PATH" ]]; then
    OBS_WEBSOCKET_PORT="$(jq -r '.server_port // empty' "$CONFIG_PATH")"
    OBS_WEBSOCKET_PASSWORD="$(jq -r '.server_password // empty' "$CONFIG_PATH")"
    if [[ -n "$OBS_WEBSOCKET_PORT" && -n "$OBS_WEBSOCKET_PASSWORD" ]]; then
      export OBS_WEBSOCKET_URL="obsws://localhost:$OBS_WEBSOCKET_PORT/$OBS_WEBSOCKET_PASSWORD"
      obs-cmd replay stop 2>/dev/null || true
      obs-cmd recording stop 2>/dev/null || true
      patience=@patience@
      waited=0
      while obs-cmd recording status-active >/dev/null 2>&1; do
        if [ "$patience" -gt 0 ] && [ "$waited" -ge "$patience" ]; then
          break
        fi
        sleep 1
        waited=$((waited + 1))
      done
    fi
  fi
  stop_obs
else
  exec @obs_launch@
fi
