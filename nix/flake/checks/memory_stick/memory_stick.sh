set -o errexit -o nounset -o pipefail
stick="$1"
payload="$2"
uefi_firmware="$3"
libreboot_firmware="$4"
report="cymenixos-memory: the system in memory of CymenixOS"
start_stick() {
  local firmware="$1" controller="$2" key="$3" log="$1.log" outcome="no report within 900 seconds" second
  shift 3
  touch "$log"
  qemu-system-x86_64 -machine pc,accel=kvm:tcg -cpu host -smp 4 -m 4096 \
    -display none -no-reboot -serial "file:$log" -nic none \
    -drive "file=$stick,if=none,format=raw,snapshot=on,id=stick" \
    -monitor "unix:$firmware.monitor,server=on,wait=off" \
    -device "$controller,id=usb" -device usb-storage,bus=usb.0,drive=stick,removable=on "$@" &
  local machine=$!
  for ((second = 0; second < 900; second++)); do
    if grep --quiet --text --fixed-strings "$report" "$log"; then
      outcome=success
      break
    fi
    if [ -n "$key" ] && [ -S "$firmware.monitor" ] && [ "$second" -lt 60 ]; then
      echo "sendkey $key" | socat - "UNIX-CONNECT:$firmware.monitor" > /dev/null || true
    fi
    if ! kill -0 "$machine" 2> /dev/null; then
      outcome="the machine ended"
      break
    fi
    sleep 1
  done
  kill "$machine" 2> /dev/null || true
  wait "$machine" || true
  if [ "$outcome" != success ]; then
    echo "error: memory_stick: $firmware: $outcome" >&2
    tr --delete '\r\000' < "$log" | tail --lines 40 >&2
    exit 1
  fi
  echo "memory_stick: $firmware starts the system in memory after $second seconds"
}
start_stick libreboot usb-ehci s -bios "$libreboot_firmware"
start_stick payload usb-ehci "" -cdrom "$payload" -boot d
start_stick uefi qemu-xhci "" -bios "$uefi_firmware"
