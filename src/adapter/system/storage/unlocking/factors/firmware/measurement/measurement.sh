image="$1"
map_signature='5f 5f 46 4d 41 50 5f 5f 01'
training_region='52 57 5f 4d 52 43 5f 43 41 43 48 45 00'
work_parent=/run
if [ -d /tmp ]; then
  work_parent=/tmp
fi
if ! work=$(mktemp -d -p "$work_parent"); then
  printf 'error: firmware-measurement: no directory for the image\n' >&2
  exit 1
fi
trap 'rm -rf "$work"' EXIT
if ! cat "$image" > "$work/image"; then
  printf 'error: firmware-measurement: %s is unreadable\n' "$image" >&2
  exit 1
fi
image_size=$(wc -c < "$work/image")
if [ "$image_size" -eq 0 ]; then
  printf 'error: firmware-measurement: %s is empty\n' "$image" >&2
  exit 1
fi
integer() {
  od -A n -t "u$2" -j "$1" -N "$2" "$work/image" | tr -d ' '
}
map_row=$(od -A n -v -t x1 "$work/image" | grep -n "^ $map_signature " |
  head -n 1 | cut -d : -f 1)
region_start=0
region_size=0
if [ -n "$map_row" ]; then
  map_start=$(((map_row - 1) * 16))
  area_count=$(integer $((map_start + 54)) 2)
  area_index=0
  while [ "$area_index" -lt "$area_count" ]; do
    area=$((map_start + 56 + area_index * 42))
    area_name=$(od -A n -t x1 -j $((area + 8)) -N 13 "$work/image")
    if [ "$area_name" = " $training_region" ]; then
      region_start=$(integer "$area" 4)
      region_size=$(integer $((area + 4)) 4)
      break
    fi
    area_index=$((area_index + 1))
  done
  region_end=$((region_start + region_size))
  if [ "$region_end" -gt "$image_size" ]; then
    printf 'error: firmware-measurement: the training region ends after %s\n' "$image" >&2
    exit 1
  fi
  if [ "$map_start" -ge "$region_start" ] && [ "$map_start" -lt "$region_end" ]; then
    printf 'error: firmware-measurement: the training region covers the map of %s\n' \
      "$image" >&2
    exit 1
  fi
fi
{
  head -c "$region_start" "$work/image"
  head -c "$region_size" /dev/zero | tr '\0' '\377'
  tail -c "+$((region_start + region_size + 1))" "$work/image"
} | sha256sum | cut -c 1-64
