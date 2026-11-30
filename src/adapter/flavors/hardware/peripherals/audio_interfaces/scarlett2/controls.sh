card="$1"
serial="$2"
shift 2
stamp_directory=/run/scarlett2
stamp="$stamp_directory/$serial"
request_pattern="^Line In ([0-9]+) Phantom Power Capture Switch$"
phantom_pattern="^numid=([0-9]+),.*name='Line In ([0-9]+)(-([0-9]+))? Phantom Power Capture Switch'$"
if [[ -e "$stamp" ]]; then
  exit 0
fi
mkdir --parents "$stamp_directory"
touch "$stamp"
control_listing=$(amixer --card "$card" controls)
for request in "$@"; do
  control="${request%=*}"
  state="${request##*=}"
  identifier="name=$control"
  if [[ "$control" =~ $request_pattern ]]; then
    position="${BASH_REMATCH[1]}"
    identifier=""
    while IFS= read -r control_line; do
      if [[ "$control_line" =~ $phantom_pattern ]]; then
        first_input="${BASH_REMATCH[2]}"
        last_input="${BASH_REMATCH[4]:-$first_input}"
        if ((position >= first_input && position <= last_input)); then
          identifier="numid=${BASH_REMATCH[1]}"
        fi
      fi
    done <<<"$control_listing"
    if [[ -z "$identifier" ]]; then
      echo "scarlett2: the interface $serial has no phantom power for its input $position" >&2
      exit 1
    fi
  fi
  amixer --card "$card" --quiet cset "$identifier" "$state"
done
