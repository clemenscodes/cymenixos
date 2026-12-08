governor="$1"
if ! governor_report=$(cpupower frequency-set --governor "$governor" 2>&1); then
  printf '%s\n' "$governor_report" >&2
  exit 1
fi
