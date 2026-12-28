modprobe mac80211_hwsim radios=2
until [ "$(find /sys/class/net -maxdepth 1 -name 'wl*' | wc --lines)" = 2 ]; do
  sleep 0.1
done
interface=$(find /sys/class/net -maxdepth 1 -name 'wl*' -printf '%f\n' | sort | tail --lines 1)
radio=$(cat "/sys/class/net/$interface/phy80211/name")
ip netns add hotel
iw phy "$radio" set netns name hotel
in_hotel() {
  ip netns exec hotel "$@"
}
in_hotel ip link set lo up
for address in 1.1.1.1 8.8.4.4 194.242.2.2 65.8.131.10 203.0.113.10 198.51.100.20; do
  in_hotel ip address add "$address/32" dev lo
done
in_hotel ip address add 10.25.64.1/21 dev "$interface"
in_hotel nft --file "$HOTEL_RULES"
printf 'interface=%s\ndriver=nl80211\nssid=FLEMINGS\nhw_mode=g\nchannel=1\n' "$interface" \
  > /run/hostapd.conf
in_hotel hostapd /run/hostapd.conf &
in_hotel ip link set "$interface" up
in_hotel dnsmasq --conf-file=/dev/null --no-resolv --no-hosts --user=root --group=root \
  --dhcp-range=10.25.71.200,10.25.71.250,255.255.248.0,1h \
  --dhcp-option=option:router,10.25.64.1 --dhcp-option=option:dns-server,10.25.64.1 \
  --dhcp-leasefile=/run/hotel-leases \
  --local=/11os.com/website.example/neverssl.com/ --address=/secure.11os.com/65.8.131.10 --address=/website.example/198.51.100.20 \
  --address=/neverssl.com/198.51.100.20
exec ip netns exec hotel python3 -I "$HOTEL_SERVER" 10.25.64.1 65.8.131.10 203.0.113.10 \
  198.51.100.20 "$HOTEL_CERTIFICATE/certificate.pem" "$HOTEL_CERTIFICATE/key.pem"
