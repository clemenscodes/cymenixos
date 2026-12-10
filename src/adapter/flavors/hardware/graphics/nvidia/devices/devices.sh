nvidia-modprobe -c 255
for information_file in /proc/driver/nvidia/gpus/*/information; do
  if [ -r "$information_file" ]; then
    device_minor="$(awk '/^Device Minor:/ { print $3 }' "$information_file")"
    nvidia-modprobe -c "$device_minor"
  fi
done
