card_interfaces() {
  for interface_path in /sys/bus/usb/devices/*:*; do
    if [ "$(cat "$interface_path/bInterfaceClass")" = 0b ]; then
      printf '%s\n' "${interface_path##*/}"
    fi
  done
}
learned_cards=""
learning_attempts=0
while true; do
  present_cards=$(card_interfaces)
  if [ "$present_cards" != "$learned_cards" ]; then
    learning_attempts=$((learning_attempts + 1))
    if [ -z "$present_cards" ] || gpg --batch --no-autostart --card-status > /dev/null ||
      [ "$learning_attempts" -ge 5 ]; then
      learned_cards=$present_cards
      learning_attempts=0
    fi
  fi
  sleep 2
done
