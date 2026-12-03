action="$1"
pause_directory=/run/lighting/pauses
if [[ "$action" == "absence" ]]; then
  if [[ ! -d "$pause_directory" ]]; then
    exit 0
  fi
  pauses=$(ls --almost-all "$pause_directory")
  if [[ -n "$pauses" ]]; then
    echo "error: lighting-pause: devices in use by guests $pauses" >&2
    exit 1
  fi
  exit 0
fi
guest="$2"
if [[ "$action" == "begin" ]]; then
  mkdir --parents "$pause_directory"
  touch "$pause_directory/$guest"
  if pkill --exact --uid openrgb openrgb; then
    attempt=0
    while ((attempt < 50)); do
      if ! pgrep --exact --uid openrgb openrgb >/dev/null; then
        exit 0
      fi
      sleep 0.1
      attempt=$((attempt + 1))
    done
    echo "error: lighting-pause: openrgb still running after 5s" >&2
    exit 1
  fi
  exit 0
fi
if [[ "$action" == "end" ]]; then
  rm --force "$pause_directory/$guest"
  exit 0
fi
echo "error: lighting-pause: unknown action $action" >&2
exit 1
