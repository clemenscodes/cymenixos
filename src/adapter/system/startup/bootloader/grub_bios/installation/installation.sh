disk="$1"
core_sector="$2"
partition_sectors="$3"
core_size=$(stat --format=%s "$core_image")
core_sectors=$(((core_size + 511) / 512))

write_little_endian() {
  value="$1"
  width="$2"
  offset="$3"
  bytes=""
  index=0
  while [ "$index" -lt "$width" ]; do
    byte=$(((value >> (8 * index)) & 255))
    bytes="$bytes$(printf '\\%03o' "$byte")"
    index=$((index + 1))
  done
  printf '%b' "$bytes" |
    dd of="$disk" bs=1 seek="$offset" conv=notrunc status=none
}

if [ "$core_sectors" -gt "$partition_sectors" ]; then
  echo "error: grub-bios-installation: core image $core_sectors sectors, partition $partition_sectors sectors" >&2
  exit 1
fi
dd if="$core_image" of="$disk" bs=512 seek="$core_sector" conv=notrunc \
  status=none
write_little_endian "$((core_sector + 1))" 8 "$((core_sector * 512 + 500))"
dd if="$boot_image" of="$disk" bs=440 count=1 conv=notrunc status=none
write_little_endian "$core_sector" 8 92
write_little_endian 37008 2 102
