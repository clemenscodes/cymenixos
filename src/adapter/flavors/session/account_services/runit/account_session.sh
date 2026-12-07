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
export DBUS_SESSION_BUS_ADDRESS="unix:path=$XDG_RUNTIME_DIR/bus"
runtime_identity=$(stat --format %i "$XDG_RUNTIME_DIR")
services_directory="$XDG_RUNTIME_DIR/service"
mkdir --parents "$services_directory"
account-services
cd "$HOME"
runsvdir -P "$services_directory" &
supervisor=$!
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
  wait "$supervisor" || :
  exit 0
}
trap end_services TERM INT
runtime_presence() {
  [ -d "$XDG_RUNTIME_DIR" ] &&
    [ "$(stat --format %i "$XDG_RUNTIME_DIR")" = "$runtime_identity" ]
}
while runtime_presence; do
  sleep 1 &
  wait $! || :
done
end_services
