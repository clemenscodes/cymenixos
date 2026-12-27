bound_window=20000
bound_minimum=1000
bound_processors=4
bound_reason=""

current_milliseconds() {
  date +%s%3N
}

processor_milliseconds() {
  local process_text process_fields
  if [ ! -r "/proc/$1/stat" ]; then
    printf '%d' "$bound_mark"
    return
  fi
  process_text=$(cat "/proc/$1/stat")
  read -r -a process_fields <<< "${process_text##*) }"
  printf '%d' "$(((process_fields[11] + process_fields[12]) * 10))"
}

bound_start() {
  bound_process="$1"
  bound_mark=0
  bound_mark=$(processor_milliseconds "$bound_process")
  bound_budget=$((bound_mark + $2 * bound_processors))
  bound_deadline=$(($(current_milliseconds) + $2))
  bound_reason=""
}

bound_passed() {
  local bound_usage
  if [ "$(current_milliseconds)" -lt "$bound_deadline" ]; then
    return 1
  fi
  bound_usage=$(processor_milliseconds "$bound_process")
  if [ "$bound_usage" -ge "$bound_budget" ]; then
    bound_reason="processor time of the limit used"
    return 0
  fi
  if [ "$((bound_usage - bound_mark))" -lt "$bound_minimum" ]; then
    bound_reason="idle"
    return 0
  fi
  bound_mark="$bound_usage"
  bound_deadline=$(($(current_milliseconds) + bound_window))
  return 1
}
