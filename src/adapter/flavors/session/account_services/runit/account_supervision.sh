account_name="$1"
account_identifier=$(id --user "$account_name")
account_group=$(id --group "$account_name")
runtime_directory="$runtime_root/$account_identifier"
runtime_ownership() {
  [ -d "$runtime_directory" ] &&
    [ "$(stat --format %u "$runtime_directory")" = "$account_identifier" ]
}
until runtime_ownership; do
  sleep 0.2
done
exec setpriv --reuid="$account_identifier" --regid="$account_group" --init-groups \
  --reset-env "$environment_program" XDG_RUNTIME_DIR="$runtime_directory" "$session_program"
