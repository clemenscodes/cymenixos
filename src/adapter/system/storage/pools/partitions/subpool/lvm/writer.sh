physical_volume="$1"
shift
start_bytes=1048576
metadata_start=4096
metadata_bytes=$((start_bytes - metadata_start))
text_start=$((metadata_start + 512))
extent_bytes=4194304
extent_sectors=$((extent_bytes / 512))
device_bytes=$(stat --format %s "$physical_volume")
device_sectors=$((device_bytes / 512))
extent_total=$(((device_bytes - start_bytes) / extent_bytes))
work_directory=$(mktemp --directory)

create_identifier() {
  head --bytes 64 /dev/urandom | base64 --wrap 0 | tr --delete '+/=' |
    cut --characters 1-32
}

dashed_identifier() {
  local text="$1"
  printf '%s-%s-%s-%s-%s-%s-%s' "${text:0:6}" "${text:6:4}" "${text:10:4}" \
    "${text:14:4}" "${text:18:4}" "${text:22:4}" "${text:26:6}"
}

print_integer() {
  local value="$1"
  local width="$2"
  local escapes=""
  local position
  for ((position = 0; position < width; position++)); do
    escapes+=$(printf '\\x%02x' "$(((value >> (8 * position)) & 255))")
  done
  printf '%b' "$escapes"
}

compute_checksum() {
  local file="$1"
  local checksum_text
  checksum_text=$({
    printf '\x2d\x7d\x2c\x51'
    cat "$file"
  } | gzip --stdout --no-name | tail --bytes 8 | head --bytes 4 |
    od --address-radix n --format u4 | tr --delete ' ')
  printf '%d' "$(((~checksum_text) & 0xffffffff))"
}

place_file() {
  local file="$1"
  local offset="$2"
  dd if="$file" of="$physical_volume" bs=1M oflag=seek_bytes seek="$offset" \
    conv=notrunc status=none
}

physical_identifier=$(create_identifier)
group_identifier=$(dashed_identifier "$(create_identifier)")
volume_text=""
start_extent=0
while [ "$#" -gt 0 ]; do
  volume_name="$1"
  volume_file="$2"
  shift 2
  volume_bytes=$(stat --format %s "$volume_file")
  extent_count=$(((volume_bytes + extent_bytes - 1) / extent_bytes))
  if [ "$((start_extent + extent_count))" -gt "$extent_total" ]; then
    echo "error: lvm-writer: volume $volume_name exceeds physical volume" >&2
    exit 1
  fi
  place_file "$volume_file" "$((start_bytes + start_extent * extent_bytes))"
  volume_identifier=$(dashed_identifier "$(create_identifier)")
  volume_text+="
$volume_name {
id = \"$volume_identifier\"
status = [\"READ\", \"WRITE\", \"VISIBLE\"]
flags = []
creation_time = 1
creation_host = \"cymenixos\"
segment_count = 1

segment1 {
start_extent = 0
extent_count = $extent_count
type = \"striped\"
stripe_count = 1

stripes = [
\"pv0\", $start_extent
]
}
}
"
  start_extent=$((start_extent + extent_count))
done

metadata_file="$work_directory/metadata"
cat > "$metadata_file" <<METADATA
$group_name {
id = "$group_identifier"
seqno = 1
format = "lvm2"
status = ["RESIZEABLE", "READ", "WRITE"]
flags = []
extent_size = $extent_sectors
max_lv = 0
max_pv = 0
metadata_copies = 0

physical_volumes {

pv0 {
id = "$(dashed_identifier "$physical_identifier")"
device = "/dev/mapper/$group_name"
status = ["ALLOCATABLE"]
flags = []
dev_size = $device_sectors
pe_start = $((start_bytes / 512))
pe_count = $extent_total
}
}

logical_volumes {
$volume_text}

}
contents = "Text Format Volume Group"
version = 1
description = ""
creation_host = "cymenixos"
creation_time = 1
METADATA
printf '\0' >> "$metadata_file"
text_bytes=$(stat --format %s "$metadata_file")
text_checksum=$(compute_checksum "$metadata_file")

header_body="$work_directory/header_body"
{
  printf '%s' ' LVM2 x[5A%r0N*>'
  print_integer 1 4
  print_integer "$metadata_start" 8
  print_integer "$metadata_bytes" 8
  print_integer 512 8
  print_integer "$text_bytes" 8
  print_integer "$text_checksum" 4
  print_integer 0 4
} > "$header_body"
truncate --size 508 "$header_body"
header_file="$work_directory/header"
{
  print_integer "$(compute_checksum "$header_body")" 4
  cat "$header_body"
} > "$header_file"

label_body="$work_directory/label_body"
{
  print_integer 32 4
  printf '%s' 'LVM2 001'
  printf '%s' "$physical_identifier"
  print_integer "$device_bytes" 8
  print_integer "$start_bytes" 8
  print_integer 0 8
  print_integer 0 16
  print_integer "$metadata_start" 8
  print_integer "$metadata_bytes" 8
  print_integer 0 16
  print_integer 2 4
  print_integer 1 4
  print_integer 0 16
} > "$label_body"
truncate --size 492 "$label_body"
label_file="$work_directory/label"
{
  printf '%s' 'LABELONE'
  print_integer 1 8
  print_integer "$(compute_checksum "$label_body")" 4
  cat "$label_body"
} > "$label_file"

place_file "$label_file" 512
place_file "$header_file" "$metadata_start"
place_file "$metadata_file" "$text_start"
rm --recursive "$work_directory"
