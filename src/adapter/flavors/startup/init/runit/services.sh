generation_services="$1"
service_root=/run/runit/service
supervision_root=/run/runit
successor_root="$service_root.successor"
plan_text() {
  if [ -e "$1" ]; then
    tail --lines +2 "$1"
  fi
}
revision_text() {
  {
    plan_text "$1/run"
    plan_text "$1/check"
    plan_text "$1/log/run"
    if [ -e "$1/finish" ]; then
      readlink --canonicalize "$1/finish"
    fi
  } | sha256sum | cut --delimiter " " --fields 1
}
link_entry() {
  if [ -e "$1" ]; then
    ln --symbolic --force --no-target-directory "$(readlink --canonicalize "$1")" "$2"
  else
    rm --force "$2"
  fi
}
restart_service() {
  case "$(sv status "$1")" in
    run:*) sv -w 10 force-restart "$1" ;;
  esac
}
target_root="$service_root"
if [ -L "$service_root" ] || [ ! -d "$service_root" ]; then
  rm --recursive --force "$successor_root"
  mkdir --parents "$successor_root"
  target_root="$successor_root"
fi
declared_names=" "
for definition in "$generation_services"/*; do
  declared_names="$declared_names$(basename "$definition") "
done
for service in "$target_root"/*/; do
  service="${service%/}"
  name=$(basename "$service")
  if [ -f "$service/revision" ] && [[ "$declared_names" != *" $name "* ]]; then
    if [ -p "$service/supervise/ok" ]; then
      sv down "$service"
    fi
    if [ -p "$service/log/supervise/ok" ]; then
      sv down "$service/log"
    fi
    rm --recursive --force "$service"
  fi
done
for definition in "$generation_services"/*; do
  name=$(basename "$definition")
  service="$target_root/$name"
  revision=$(revision_text "$definition")
  previous_revision=""
  if [ -f "$service/revision" ]; then
    previous_revision=$(cat "$service/revision")
  fi
  staging="$service"
  if [ ! -d "$service" ]; then
    staging="$target_root/.$name"
    rm --recursive --force "$staging"
  fi
  mkdir --parents "$staging"
  link_entry "$definition/run" "$staging/run"
  link_entry "$definition/finish" "$staging/finish"
  link_entry "$definition/check" "$staging/check"
  ln --symbolic --force --no-target-directory "$supervision_root/supervise.$name" \
    "$staging/supervise"
  if [ -e "$definition/log/run" ]; then
    mkdir --parents "$staging/log"
    link_entry "$definition/log/run" "$staging/log/run"
    ln --symbolic --force --no-target-directory "$supervision_root/supervise.$name.log" \
      "$staging/log/supervise"
  else
    rm --recursive --force "$staging/log"
  fi
  printf '%s\n' "$revision" > "$staging/revision"
  if [ "$staging" != "$service" ]; then
    mv --no-target-directory "$staging" "$service"
  elif [ -n "$previous_revision" ] && [ "$previous_revision" != "$revision" ] &&
    [ -p "$service/supervise/ok" ]; then
    restart_service "$service"
    if [ -p "$service/log/supervise/ok" ]; then
      restart_service "$service/log"
    fi
  fi
done
if [ "$target_root" = "$successor_root" ]; then
  if [ -L "$service_root" ]; then
    mv --exchange --no-target-directory "$successor_root" "$service_root"
    rm --force "$successor_root"
  else
    mv --no-target-directory "$successor_root" "$service_root"
  fi
fi
