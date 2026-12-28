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
supervisor_presence() {
  local supervisor_status
  if supervisor_status=$(sv status "$1" 2>&1); then
    return 0
  fi
  if [[ "$supervisor_status" == *"runsv not running"* ]]; then
    return 1
  fi
  echo "service-publication: $supervisor_status" >&2
  exit 1
}
retire_service() {
  retired="$(dirname "$1")/.$(basename "$1").retired"
  rm --recursive --force "$retired"
  mv --no-target-directory "$1" "$retired"
  if [ -p "$retired/log/supervise/ok" ] && supervisor_presence "$retired/log"; then
    sv exit "$retired/log" > /dev/null
  fi
  if [ -p "$retired/supervise/ok" ] && supervisor_presence "$retired"; then
    sv exit "$retired" > /dev/null
    attempt=0
    while supervisor_presence "$retired"; do
      attempt=$((attempt + 1))
      if [ "$attempt" -gt 100 ]; then
        echo "service-publication: the supervisor of $1 did not end" >&2
        exit 1
      fi
      sleep 0.1
    done
  fi
  rm --recursive --force "$retired"
}
restart_service() {
  local service_status
  if ! service_status=$(sv status "$1" 2>&1); then
    return 0
  fi
  case "$service_status" in
    run:*) ;;
    *) return 0 ;;
  esac
  if ! sv -w 30 force-restart "$1"; then
    echo "service-publication: $1 reports no run within 30 seconds of its restart;" \
      "its supervisor goes on starting it: $(sv status "$1" 2>&1)" >&2
  fi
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
    retire_service "$service"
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
