data_path=""
while [ "$#" -gt 0 ]; do
  argument="$1"
  shift
  if [ "$argument" = "--" ]; then
    break
  fi
  data_path="${data_path:+$data_path:}$argument/share"
done
if [ "$#" -eq 0 ]; then
  echo "error: private-session-bus: no command after --" >&2
  exit 2
fi
export XDG_DATA_DIRS="$data_path"
exec dbus-run-session --dbus-daemon="$daemon_program" --config-file "$configuration_file" -- "$@"
