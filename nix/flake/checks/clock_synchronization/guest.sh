base_time=$(date --utc --date "2026-12-29 12:00:00" +%s)
wrong_time=$(date --utc --date "2024-07-06 00:00:00" +%s)
refuse() {
  echo "error: clock: $1: system $(date --utc), hardware $(hwclock --utc --get)"
  tail -n 20 /var/log/chrony/current || true
  wg show || true
  exit 1
}
report() {
  echo "guest: $(cut --delimiter ' ' --fields 1 /proc/uptime)s $1"
}
await() {
  attempt_count=240
  until "${@:2}"; do
    attempt_count=$((attempt_count - 1))
    if [ "$attempt_count" -eq 0 ]; then
      refuse "$1"
    fi
    sleep 0.5
  done
  report "$1"
}
set_clocks() {
  date --utc --set "@$1" > /dev/null
  hwclock --utc --systohc
}
clock_in_range() {
  [ "$(date +%s)" -ge "$1" ] && [ "$(date +%s)" -lt "$2" ]
}
hardware_clock_in_range() {
  hardware_time=$(date --date "$(hwclock --utc --get)" +%s)
  [ "$hardware_time" -ge "$1" ] && [ "$hardware_time" -lt "$2" ]
}
create_relay() {
  if ip -n relay link show relay_tunnel > /dev/null 2>&1; then
    ip -n relay link delete relay_tunnel
  fi
  ip -n relay link add relay_tunnel type wireguard
  ip netns exec relay wg set relay_tunnel listen-port 51820 \
    private-key relay_key peer "$(wg pubkey < machine_key)" allowed-ips 10.9.0.2/32
  ip -n relay address add 10.9.0.1/24 dev relay_tunnel
  ip -n relay link set relay_tunnel up
}
create_tunnel() {
  ip link add tunnel type wireguard
  wg set tunnel private-key machine_key peer "$(wg pubkey < relay_key)" \
    endpoint 192.0.2.1:51820 allowed-ips 10.9.0.0/24 persistent-keepalive 1
  ip address add 10.9.0.2/24 dev tunnel
  ip link set tunnel up
}
cut_power() {
  sv down chrony
  ip link delete tunnel
}
tunnel_answers() {
  ping -c 1 -W 1 10.9.0.1 > /dev/null
}
expect_lockout() {
  for _ in $(seq 12); do
    if tunnel_answers; then
      refuse "the relay refuses the handshake of a clock $1"
    fi
  done
  report "the relay refuses the handshake of a clock $1"
}

start_time=$(date --utc --date "2031-01-01 00:00:00" +%s)
if ! clock_in_range $((start_time + 60)) $((start_time + 3600)); then
  refuse "the start restores the clock from its record"
fi
report "the start restores the clock from its record"
rm "$RECORD_DIRECTORY/time"
sv restart clock_record
await "the running machine records its time" test -s "$RECORD_DIRECTORY/time"
sv down clock_record chrony

cd "$(mktemp --directory)"
umask 077
wg genkey > machine_key
wg genkey > relay_key
modprobe --all wireguard veth
ip netns add relay
ip link add machine_link type veth peer name relay_link netns relay
ip address add 192.0.2.2/24 dev machine_link
ip link set machine_link up
ip -n relay address add 192.0.2.1/24 dev relay_link
ip -n relay link set relay_link up
ip -n relay link set lo up

set_clocks "$base_time"
create_relay
create_tunnel
await "the relay accepts a handshake" tunnel_answers
last_handshake=$(date +%s)
cut_power

set_clocks "$wrong_time"
create_tunnel
expect_lockout "that is years behind"
cut_power
set_clocks $((last_handshake - 59))
create_tunnel
expect_lockout "a minute behind the last handshake"
cut_power

echo $((last_handshake - 59)) > "$RECORD_DIRECTORY/time"
set_clocks "$wrong_time"
clock-restoration "$RECORD_DIRECTORY"
create_tunnel
await "the restored clock is later than the last handshake" tunnel_answers
cut_power

set_clocks "$base_time"
create_relay
date +%s > "$RECORD_DIRECTORY/time"
set_clocks "$wrong_time"
clock-restoration "$RECORD_DIRECTORY"
create_tunnel
await "the tunnel opens with the whole margin ahead" tunnel_answers
ip netns exec relay python3 -I "$TIME_SERVER" "$base_time" &
sv up chrony
await "a server beyond the tunnel sets the clock back" \
  clock_in_range "$base_time" $((base_time + 60))
for _ in $(seq 100); do
  if ! tunnel_answers && ! tunnel_answers; then
    refuse "the tunnel stays open through its next handshakes"
  fi
  sleep 2
done
handshake_time=$(wg show tunnel latest-handshakes | cut --fields 2)
if [ "$handshake_time" -lt $((base_time + 100)) ]; then
  refuse "the tunnel renews its handshake after the clock went back"
fi
report "the tunnel stays open through its next handshakes"

sv down chrony
rm "$RECORD_DIRECTORY/time"
ip link delete tunnel
create_relay
set_clocks "$wrong_time"
create_tunnel
sv up chrony
await "a server sets a clock that is years behind" \
  clock_in_range "$base_time" $((base_time + 3600))
await "the hardware clock follows" \
  hardware_clock_in_range "$base_time" $((base_time + 3600))
echo "guest: the clock corrects itself"
