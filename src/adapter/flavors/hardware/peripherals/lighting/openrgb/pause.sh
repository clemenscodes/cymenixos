action="$1"
pause_directory=/run/lighting/pauses
if [[ "$action" == "absence" ]]; then
  if [[ ! -d "$pause_directory" ]]; then
    exit 0
  fi
  pauses=$(ls --almost-all "$pause_directory")
  if [[ -n "$pauses" ]]; then
    echo "lighting-pause: a guest of the hypervisor uses the devices of the lighting: $pauses" >&2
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
    echo "lighting-pause: the server of the lighting runs on after five seconds" >&2
    exit 1
  fi
  exit 0
fi
if [[ "$action" == "end" ]]; then
  rm --force "$pause_directory/$guest"
  exit 0
fi
echo "lighting-pause: the action $action is neither begin, end nor absence" >&2
exit 1
