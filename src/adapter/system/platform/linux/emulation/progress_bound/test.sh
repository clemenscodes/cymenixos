bound_window=1000
bound_minimum=50

fail() {
  echo "error: progress_bound: $1" >&2
  exit 1
}

work() {
  local work_end=$(($(date +%s%3N) + $1))
  while [ "${EPOCHREALTIME/[.,]/}" -lt "$((work_end * 1000))" ]; do
    :
  done
}

await_bound() {
  until bound_passed; do
    sleep 0.05
  done
}

sleep 600 &
sleeper=$!
bound_start "$sleeper" 500
await_bound
kill "$sleeper"
if [ "$bound_reason" != idle ]; then
  fail "a process that sleeps ended with: $bound_reason"
fi

work 600000 &
worker=$!
bound_start "$worker" 500
await_bound
kill "$worker"
if [ "$bound_reason" != "processor time of the limit used" ]; then
  fail "a process that loops ended with: $bound_reason"
fi

(
  for ((step = 0; step < 15; step++)); do
    work 100
    sleep 0.1
  done
) &
slow_worker=$!
bound_start "$slow_worker" 1000
while kill -0 "$slow_worker" 2> /dev/null; do
  if bound_passed; then
    if kill -0 "$slow_worker" 2> /dev/null; then
      fail "a slow process that works ended with: $bound_reason"
    fi
  fi
  sleep 0.05
done
