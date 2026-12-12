bus_identity() {
  if [ -S "$XDG_RUNTIME_DIR/bus" ]; then
    stat --format %i "$XDG_RUNTIME_DIR/bus"
  fi
}
bus_activation
bus_identity_text=$(bus_identity)
services_directory="$XDG_RUNTIME_DIR/session_service"
supervisor_file="$XDG_RUNTIME_DIR/session_supervisor"
mkdir --parents "$services_directory"
if [ -f "$supervisor_file" ]; then
  previous_supervisor=$(cat "$supervisor_file")
  if [ -d "/proc/$previous_supervisor" ] &&
    [ "$(cat "/proc/$previous_supervisor/comm")" = runsvdir ]; then
    kill -HUP "$previous_supervisor"
    while [ -d "/proc/$previous_supervisor" ]; do
      sleep 0.1
    done
  fi
fi
session_environment="$XDG_RUNTIME_DIR/session_environment"
rm --recursive --force "$session_environment"
mkdir --parents "$session_environment"
while IFS= read -r -d '' entry; do
  printf '%s' "${entry#*=}" > "$session_environment/${entry%%=*}"
done < <(env --null)
for service in "$services_directory"/*/; do
  if [ -d "$service" ]; then
    environment="$service/env"
    rm --recursive --force "$environment"
    cp --recursive "$session_environment" "$environment"
  fi
done
runsvdir -P "$services_directory" &
supervisor=$!
printf '%s\n' "$supervisor" > "$supervisor_file"
display_socket=""
if [ -n "${WAYLAND_DISPLAY-}" ]; then
  display_socket="$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY"
elif [ -n "${DISPLAY-}" ]; then
  display_number="${DISPLAY#*:}"
  display_socket="/tmp/.X11-unix/X${display_number%%.*}"
fi
if [ -n "$display_socket" ]; then
  while [ -S "$display_socket" ]; do
    sleep 1
    current_bus_identity=$(bus_identity)
    if [ -n "$current_bus_identity" ] && [ "$current_bus_identity" != "$bus_identity_text" ] &&
      bus_activation; then
      bus_identity_text="$current_bus_identity"
      bus_clients=()
      for service in "$services_directory"/*/; do
        if [ -p "$service/supervise/ok" ]; then
          bus_clients+=("${service%/}")
        fi
      done
      if [ "${#bus_clients[@]}" -gt 0 ] && ! sv restart "${bus_clients[@]}"; then
        echo "graphical-session-services: a session service did not restart" >&2
      fi
    fi
  done
  kill -HUP "$supervisor"
fi
wait "$supervisor"
