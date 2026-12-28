set -o errexit -o nounset -o pipefail
time_bound=300
failure_count=0
start_supervision() {
  service="$1"
  finish_program="$2"
  ending="$3"
  mkdir "$service"
  ln --symbolic "$finish_program" "$service/finish"
  {
    printf '#!%s\n' "$BASH"
    printf 'echo start >> starts\n'
    printf 'if [ "$(wc --lines < starts)" -gt 1 ]; then exec sleep infinity; fi\n'
    printf '%s\n' "$ending"
  } > "$service/run"
  chmod +x "$service/run"
  runsv "$service" &
  supervisor=$!
}
sleep_presence() {
  local process child
  process=$(cat "$service/supervise/pid" 2> /dev/null || true)
  if [ -z "$process" ]; then
    return 1
  fi
  child=$(cat "/proc/$process/task/$process/children" 2> /dev/null || true)
  for candidate in $process $child; do
    if [ "$(cat "/proc/$candidate/comm" 2> /dev/null || true)" = sleep ]; then
      return 0
    fi
  done
  return 1
}
supervision_outcome() {
  local state
  state=$(cat "$service/supervise/stat" 2> /dev/null || true)
  if [ -f "$service/starts" ] && [ "$(wc --lines < "$service/starts")" -gt 1 ]; then
    echo restart
  elif [[ "$state" == finish* ]] && sleep_presence; then
    echo delay
  elif [ "$expectation" = stop ] && [[ "$state" == down* ]]; then
    echo stop
  fi
}
check_outcome() {
  expectation="$1"
  deadline=$((SECONDS + time_bound))
  outcome=""
  while [ -z "$outcome" ] && [ "$SECONDS" -lt "$deadline" ]; do
    outcome=$(supervision_outcome)
    sleep 0.05
  done
  if [ "$outcome" != "$expectation" ]; then
    echo "error: restart_delay: $service: ${outcome:-no outcome} instead of $expectation" >&2
    failure_count=$((failure_count + 1))
  fi
  process=$(cat "$service/supervise/pid")
  kill -KILL "$supervisor"
  wait "$supervisor" 2> /dev/null || true
  if [ -n "$process" ]; then
    kill -KILL "$process" 2> /dev/null || true
  fi
}
await_start() {
  until [ -f "$service/ready" ]; do
    sleep 0.05
  done
}
position=0
for finish_program in "$@"; do
  position=$((position + 1))
  while read -r name expectation ending; do
    start_supervision "$position-$name" "$finish_program" "$ending"
    check_outcome "$expectation"
  done <<'CASES'
success restart exit 0
failure delay exit 1
segmentation_fault delay kill -SEGV $$
abortion delay kill -ABRT $$
forced_end delay kill -KILL $$
termination restart kill -TERM $$
CASES
  start_supervision "$position-stop" "$finish_program" \
    "trap '' TERM; touch ready; while true; do sleep 0.1; done"
  await_start
  sv -w 1 force-stop "$PWD/$service" || true
  check_outcome stop
done
if [ "$failure_count" -gt 0 ]; then
  exit 1
fi
