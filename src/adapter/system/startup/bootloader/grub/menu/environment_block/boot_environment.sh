empty_block="$1"
block_file="$2"
block_directory=$(dirname "$block_file")
if [ ! -d "$(dirname "$block_directory")" ]; then
  exit 0
fi
mkdir --parents "$block_directory"
if [ ! -e "$block_file" ] ||
  [ "$(stat --format %s "$block_file")" != "$(stat --format %s "$empty_block")" ]; then
  cp "$empty_block" "$block_file"
  sync "$block_file" "$block_directory"
elif ! cmp --silent "$empty_block" "$block_file"; then
  dd if="$empty_block" of="$block_file" conv=notrunc,fsync status=none
fi
