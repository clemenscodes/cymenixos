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
for service in "$services_directory"/*/; do
  if [ -d "$service" ]; then
    environment="$service/env"
    rm --recursive --force "$environment"
    mkdir --parents "$environment"
    while IFS= read -r -d '' entry; do
      printf '%s' "${entry#*=}" > "$environment/${entry%%=*}"
    done < <(env --null)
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
  done
  kill -HUP "$supervisor"
fi
wait "$supervisor"
