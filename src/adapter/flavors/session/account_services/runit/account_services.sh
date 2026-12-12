if [ -z "${XDG_RUNTIME_DIR-}" ]; then
  XDG_RUNTIME_DIR="$runtime_root/$(id --user)"
fi
services_dir="$XDG_RUNTIME_DIR/service"
session_dir="$XDG_RUNTIME_DIR/session_service"
if [ ! -d "$services_dir" ]; then
  exit 0
fi
mkdir --parents "$session_dir"
account_name=$(id --user --name)
account_record=$(getent passwd "$(id --user)")
account_home=$(cut --delimiter : --fields 6 <<< "$account_record")
account_directory="$account_root/$account_name"
if [ -d "$account_home/$home_services" ]; then
  account_directory="$account_home/$home_services"
fi
session_environment=""
if [ -d "$XDG_RUNTIME_DIR/session_environment" ]; then
  session_environment="$XDG_RUNTIME_DIR/session_environment"
fi
declared_login_names=" "
declared_session_names=" "
for definition in "$machine_root"/* "$account_directory"/* \
  "$account_home/$home_definitions"/*; do
  if [ ! -e "$definition/run" ]; then
    continue
  fi
  name=$(basename "$definition")
  base_dir="$services_dir"
  if [ -e "$definition/session" ]; then
    base_dir="$session_dir"
    declared_session_names="$declared_session_names$name "
  else
    declared_login_names="$declared_login_names$name "
  fi
  service="$base_dir/$name"
  revision=$({
    tail --lines +2 "$definition/run"
    if [ -e "$definition/finish" ]; then
      readlink --canonicalize "$definition/finish"
    fi
  } | sha256sum | cut --delimiter " " --fields 1)
  previous_revision=""
  if [ -f "$service/revision" ]; then
    previous_revision=$(cat "$service/revision")
  fi
  target="$service"
  if [ ! -d "$service" ]; then
    target="$base_dir/.$name"
    rm --recursive --force "$target"
  fi
  mkdir --parents "$target" "$XDG_RUNTIME_DIR/supervise.$name"
  ln --symbolic --force "$definition/run" "$target/run"
  if [ -e "$definition/finish" ]; then
    ln --symbolic --force "$definition/finish" "$target/finish"
  fi
  ln --symbolic --force --no-dereference "$XDG_RUNTIME_DIR/supervise.$name" \
    "$target/supervise"
  printf '%s\n' "$revision" > "$target/revision"
  if [ -e "$definition/session" ] && [ "$target" != "$service" ] &&
    [ -n "$session_environment" ]; then
    cp --recursive "$session_environment" "$target/env"
  fi
  if [ "$target" != "$service" ]; then
    mv "$target" "$service"
  elif [ -n "$previous_revision" ] && [ "$previous_revision" != "$revision" ] &&
    [ -p "$service/supervise/ok" ]; then
    case "$(sv status "$service")" in
      run:*)
        if ! sv -w 10 force-restart "$service"; then
          echo "account-services: $name did not restart within 10 seconds" >&2
        fi
        ;;
    esac
  fi
done
for service in "$services_dir"/*/; do
  name=$(basename "$service")
  if [ -f "$service/revision" ] && [[ "$declared_login_names" != *" $name "* ]]; then
    rm --recursive --force "$service"
  fi
done
for service in "$session_dir"/*/; do
  name=$(basename "$service")
  if [ -f "$service/revision" ] && [[ "$declared_session_names" != *" $name "* ]]; then
    rm --recursive --force "$service"
  fi
done
