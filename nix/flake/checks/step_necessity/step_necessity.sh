set -o errexit -o nounset -o pipefail
failure_count=0
check_program() {
  local name="$1" program="$2" expectation="$3" report_count="$4" status=0 outcome
  outcome=$("$program" 2> errors | tr '\n' ' ') || status=$?
  outcome="$outcome$status"
  if [ "$outcome" != "$expectation" ]; then
    echo "error: step_necessity: $name: $outcome instead of $expectation" >&2
    failure_count=$((failure_count + 1))
  fi
  if [ "$(grep --count 'the machine goes on without it' errors)" != "$report_count" ]; then
    echo "error: step_necessity: $name reports otherwise:" >&2
    cat errors >&2
    failure_count=$((failure_count + 1))
  fi
}
check_program "a start without the step" "$1" "next handoff 0" 1
check_program "a start that needs the step" "$2" "rescue 0" 0
check_program "a switch without the step" "$3" "next 1" 1
if [ "$failure_count" -gt 0 ]; then
  exit 1
fi
