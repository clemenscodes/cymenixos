card_interfaces() {
  for interface_path in /sys/bus/usb/devices/*:*; do
    if [ "$(cat "$interface_path/bInterfaceClass")" = 0b ]; then
      printf '%s\n' "${interface_path##*/}"
    fi
  done
}
learned_cards=""
while true; do
  present_cards=$(card_interfaces)
  if [ "$present_cards" != "$learned_cards" ]; then
    if [ -z "$present_cards" ] || gpg --batch --card-status > /dev/null; then
      learned_cards=$present_cards
    fi
  fi
  sleep 2
done
