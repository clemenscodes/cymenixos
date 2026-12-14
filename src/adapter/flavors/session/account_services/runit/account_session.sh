program_path="$PATH"
if [ -r /etc/environment ]; then
  while IFS= read -r environment_line; do
    case "$environment_line" in
      [A-Za-z_]*=*) export "${environment_line?}" ;;
    esac
  done < /etc/environment
fi
set +u
. /etc/profile
if [ -r "$HOME/.profile" ]; then
  . "$HOME/.profile"
fi
set -u
export PATH="$PATH:$program_path"
export_bus_variables
services_directory="$XDG_RUNTIME_DIR/service"
mkdir --parents "$services_directory"
account-services
cd "$HOME"
supervisor_file="$XDG_RUNTIME_DIR/account_supervisor"
supervisor=""
if [ -f "$supervisor_file" ]; then
  previous_supervisor=$(cat "$supervisor_file")
  if [ -d "/proc/$previous_supervisor" ] &&
    [ "$(cat "/proc/$previous_supervisor/comm")" = runsvdir ]; then
    supervisor="$previous_supervisor"
  fi
fi
if [ -z "$supervisor" ]; then
  setsid runsvdir -P "$services_directory" &
  supervisor=$!
  printf '%s\n' "$supervisor" > "$supervisor_file"
fi
trap 'exit 0' TERM INT
end_services() {
  running_services=()
  for service in "$services_directory"/*/; do
    if [ -p "$service/supervise/ok" ]; then
      running_services+=("${service%/}")
    fi
  done
  if [ "${#running_services[@]}" -gt 0 ] &&
    ! sv -w 10 force-stop "${running_services[@]}"; then
    echo "account-session: a service was killed after ten seconds" >&2
  fi
  kill -HUP "$supervisor"
  while [ -d "/proc/$supervisor" ]; do
    sleep 0.1
  done
}
runtime_presence() {
  local recorded_supervisor
  [ -f "$supervisor_file" ] &&
    read -r recorded_supervisor < "$supervisor_file" &&
    [ "$recorded_supervisor" = "$supervisor" ]
}
while runtime_presence && [ -d "/proc/$supervisor" ]; do
  sleep 1 &
  pause_status=0
  wait $! || pause_status=$?
  if [ "$pause_status" != 0 ] && [ "$pause_status" -lt 128 ]; then
    echo "error: account-session: pause ended with status $pause_status" >&2
  fi
done
end_services
