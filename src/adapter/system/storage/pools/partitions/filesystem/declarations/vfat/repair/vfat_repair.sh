device="$1"
if ! block_device=$(findfs "$device" 2> /dev/null) || [ ! -e "$block_device" ]; then
  exit 1
fi
if findmnt --source "$block_device" > /dev/null; then
  exit 0
fi
repair_status=0
repair_text=$(fsck.fat -a "$block_device" 2>&1) || repair_status=$?
case "$repair_status" in
  0) ;;
  1) echo "vfat-repair: $device: $repair_text" >&2 ;;
  *) echo "error: vfat-repair: $device: $repair_text" >&2 ;;
esac
