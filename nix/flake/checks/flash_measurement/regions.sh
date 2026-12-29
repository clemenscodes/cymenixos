set -euo pipefail
measurement="$1"
image="$2"
shift 2
shells=("$@")

fail() {
  printf 'error: flash_measurement: %s\n' "$1" >&2
  exit 1
}

area_extent() {
  cbfstool "$image" layout -w |
    sed --quiet "s/^ *'$1' (.*size \([0-9]*\), offset \([0-9]*\)).*/\2 \1/p"
}

write_changed_byte() {
  local former
  former=$(od --address-radix n --format u1 --skip-bytes "$2" --read-bytes 1 "$1" | tr --delete ' ')
  printf '%b' "\\0$(printf '%o' $((former ^ 1)))" |
    dd of="$1" bs=1 seek="$2" conv=notrunc status=none
}

write_integer() {
  local value="$3"
  local text=""
  local index
  for index in 0 1 2 3; do
    text="$text\\0$(printf '%o' $(((value >> (index * 8)) & 255)))"
  done
  printf '%b' "$text" | dd of="$1" bs=1 seek="$2" conv=notrunc status=none
}

read -r training_start training_size < <(area_extent RW_MRC_CACHE)
read -r map_start map_size < <(area_extent FMAP)
read -r code_start code_size < <(area_extent COREBOOT)
read -r bios_start bios_size < <(area_extent BIOS)
image_size=$(stat --format %s "$image")
training_end=$((training_start + training_size))
printf 'flash_measurement: BIOS %s+%s, RW_MRC_CACHE %s+%s, FMAP %s+%s, COREBOOT %s+%s\n' \
  "$bios_start" "$bios_size" "$training_start" "$training_size" "$map_start" "$map_size" \
  "$code_start" "$code_size"
if [ "$((bios_start + bios_size))" -ne "$image_size" ]; then
  fail "the BIOS does not end with the image"
fi

descriptor_offset=16
ethernet_offset=$((0x1000 + 5))
management_offset=$((0x3000 + 5))
unused_offset=$((0x21000 + 5))
refusal_offsets=(
  0
  "$descriptor_offset"
  "$ethernet_offset"
  "$management_offset"
  "$unused_offset"
  "$((training_start - 1))"
  "$training_end"
  "$((map_start + 32))"
  "$((map_start + map_size - 1))"
  "$code_start"
  "$((code_start + code_size / 2))"
  "$((image_size - 1))"
)
acceptance_offsets=(
  "$training_start"
  "$((training_start + training_size / 2))"
  "$((training_end - 1))"
)

fresh_digest=$(sha256sum < "$image" | cut --characters 1-64)
map_area_start=$((map_start + 56))
while [ "$(dd if="$image" bs=1 skip=$((map_area_start + 8)) count=12 status=none |
  tr --delete '\0')" != RW_MRC_CACHE ]; do
  map_area_start=$((map_area_start + 42))
  if [ "$map_area_start" -ge "$((map_start + map_size))" ]; then
    fail "the map names no RW_MRC_CACHE"
  fi
done

for shell in "${shells[@]}"; do
  read -r -a shell_words <<< "$shell"
  image_digest() {
    "${shell_words[@]}" "$measurement" "$1"
  }
  expect_refusal() {
    local digest
    if digest=$(image_digest changed.rom) && [ "$digest" = "$fresh_digest" ]; then
      fail "$shell accepts $1"
    fi
  }
  expect_error() {
    if image_digest "$1" > /dev/null; then
      fail "$shell measures $2"
    fi
  }
  if [ "$(image_digest "$image")" != "$fresh_digest" ]; then
    fail "$shell measures a fresh image otherwise than sha256sum"
  fi
  if [ "$("${shell_words[@]}" -s "$image" < "$measurement")" != "$fresh_digest" ]; then
    fail "$shell measures otherwise from its standard input"
  fi
  for offset in "${acceptance_offsets[@]}"; do
    cp "$image" changed.rom
    write_changed_byte changed.rom "$offset"
    if [ "$(image_digest changed.rom)" != "$fresh_digest" ]; then
      fail "$shell refuses the memory training at $offset"
    fi
  done
  cp "$image" changed.rom
  dd if="$image" of=changed.rom bs=4096 skip=$((code_start / 4096)) \
    seek=$((training_start / 4096)) count=$((training_size / 4096)) conv=notrunc status=none
  if [ "$(image_digest changed.rom)" != "$fresh_digest" ]; then
    fail "$shell refuses a filled memory training"
  fi
  for offset in "${refusal_offsets[@]}"; do
    cp "$image" changed.rom
    write_changed_byte changed.rom "$offset"
    expect_refusal "a changed byte at $offset"
  done
  cp "$image" changed.rom
  dd if="$image" of=changed.rom bs=4096 skip=$((map_start / 4096)) \
    seek=$((training_start / 4096)) count=1 conv=notrunc status=none
  expect_refusal "a map within the memory training"
  cp "$image" changed.rom
  write_integer changed.rom "$map_area_start" "$code_start"
  expect_refusal "a map that names the code as the memory training"
  cp "$image" changed.rom
  write_integer changed.rom "$((map_area_start + 4))" "$((map_start + map_size - training_start))"
  expect_error changed.rom "a memory training that covers the map"
  cp "$image" changed.rom
  write_integer changed.rom "$((map_area_start + 4))" "$image_size"
  expect_error changed.rom "a memory training that ends after the image"
  : > empty.rom
  expect_error empty.rom "an empty image"
  expect_error absent.rom "an absent image"
  head --bytes 65536 /dev/zero > plain.rom
  if [ "$(image_digest plain.rom)" != "$(sha256sum < plain.rom | cut --characters 1-64)" ]; then
    fail "$shell measures an image without a map otherwise than sha256sum"
  fi
  printf 'flash_measurement: %s accepts the memory training and refuses every other change\n' \
    "$shell"
done
