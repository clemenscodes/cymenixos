report() {
  echo "guest: $(cut --delimiter ' ' --fields 1 /proc/uptime)s $1"
}
refuse() {
  echo "error: hotel: $1"
  mullvad status || true
  exit 1
}
fetch() {
  "$@" curl --silent --show-error --location --max-time 8 \
    --cacert "$HOTEL_CERTIFICATE/certificate.pem" "${request[@]}" 2>&1 || true
}
window=(mullvad-exclude bwrap --dev-bind / / --tmpfs /run/nscd --)
expect() {
  expectation=$1
  pattern=$2
  shift 2
  answer=$(fetch "$@")
  if [[ "$answer" != *"$pattern"* ]]; then
    refuse "$expectation, but the answer is: $answer"
  fi
  report "$expectation"
}
expect_state() {
  deadline=$(($(date +%s) + $3))
  until [[ "$(mullvad status)" == *"$2"* ]]; do
    if [ "$(date +%s)" -ge "$deadline" ]; then
      refuse "$1"
    fi
    sleep 0.5
  done
  report "$1"
}
expect_connection_attempt() {
  deadline=$(($(date +%s) + 60))
  while [[ "$(mullvad status)" == *Disconnected* ]]; do
    if [ "$(date +%s)" -ge "$deadline" ]; then
      refuse "the setup of mullvad connects"
    fi
    sleep 0.5
  done
  report "the setup of mullvad connects"
}
expect_lockdown() {
  if [[ "$(mullvad lockdown-mode get)" != *": $1" ]]; then
    refuse "lockdown is $1 $2"
  fi
  report "lockdown is $1 $2"
}
blockage="Could not resolve host"
login_page="FLEMINGS login"
portal=(http://neverssl.com)
login=(--data accept=1 https://secure.11os.com/login)
website=(http://website.example)

until nmcli device wifi connect FLEMINGS; do
  if [ "$(cut --delimiter . --fields 1 /proc/uptime)" -gt 90 ]; then
    refuse "the machine connects to FLEMINGS"
  fi
  sleep 1
done
expect_state "the daemon blocks the network" "locked" 60
expect_lockdown on "before any login"
request=("${portal[@]}")
expect "the login page is blocked outside the window" "$blockage"

case "$HOTEL_COURSE" in
  window)
    expect "the window shows the login page" "$login_page" "${window[@]}"
    request=("${login[@]}")
    expect "the window logs in" welcome "${window[@]}"
    expect_state "mullvad connects by itself after the login" Connecting 90
    expect_lockdown on "after the login"
    request=("${website[@]}")
    expect "the internet stays blocked outside the refused tunnel" "$blockage"
    ;;
  disconnection)
    expect_connection_attempt
    mullvad lockdown-mode set off
    mullvad disconnect
    expect_state "mullvad disconnects" Disconnected 20
    request=("${portal[@]}")
    expect "the login page opens without lockdown" "$login_page"
    request=("${login[@]}")
    expect "the machine logs in" welcome
    request=("${website[@]}")
    for _ in $(seq 10); do
      expect "the internet stays open" "the internet"
      sleep 2
    done
    expect_state "mullvad stays disconnected" Disconnected 1
    expect_lockdown off "as the person set it"
    ;;
esac
echo "guest: every expectation of the $HOTEL_COURSE is met"
