if [ -z "${XDG_RUNTIME_DIR-}" ]; then
  XDG_RUNTIME_DIR="$runtime_root/$(id --user)"
fi
services_dir="$XDG_RUNTIME_DIR/service"
if [ ! -d "$services_dir" ]; then
  exit 0
fi
account_name=$(id --user --name)
account_record=$(getent passwd "$(id --user)")
account_home=$(cut --delimiter : --fields 6 <<< "$account_record")
account_directory="$account_root/$account_name"
if [ -d "$account_home/$home_services" ]; then
  account_directory="$account_home/$home_services"
fi
session_environment=""
for service in "$services_dir"/*/; do
  if [ -d "$service/env" ]; then
    session_environment="$service/env"
    break
  fi
done
declared_names=" "
for definition in "$machine_root"/* "$account_directory"/* \
  "$account_home/$home_definitions"/*; do
  if [ ! -e "$definition/run" ]; then
    continue
  fi
  name=$(basename "$definition")
  declared_names="$declared_names$name "
  service="$services_dir/$name"
  revision=$(readlink --canonicalize "$definition/run")
  previous_revision=""
  if [ -f "$service/revision" ]; then
    previous_revision=$(cat "$service/revision")
  fi
  target="$service"
  if [ ! -d "$service" ]; then
    target="$services_dir/.$name"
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
  if [ -e "$definition/session" ]; then
    ln --symbolic --force "$definition/session" "$target/session"
    if [ "$target" != "$service" ]; then
      if [ -n "$session_environment" ]; then
        cp --recursive "$session_environment" "$target/env"
      else
        touch "$target/down"
      fi
    fi
  fi
  if [ "$target" != "$service" ]; then
    mv "$target" "$service"
  elif [ -n "$previous_revision" ] && [ "$previous_revision" != "$revision" ]; then
    case "$(sv status "$service")" in
      run:*) sv restart "$service" ;;
    esac
  fi
done
for service in "$services_dir"/*/; do
  name=$(basename "$service")
  if [ -f "$service/revision" ] && [[ "$declared_names" != *" $name "* ]]; then
    rm --recursive --force "$service"
  fi
done
