set -o errexit -o nounset -o pipefail
environment_program="$1"
repair_program="$2"
fail() {
  echo "error: boot_file_repair: $1" >&2
  exit 1
}
head --bytes 1024 /dev/zero | tr '\0' '#' > empty_block
"$environment_program" "$PWD/empty_block" "$PWD/boot/EFI/cymenixos/grubenv"
if [ -e boot ]; then
  fail "a machine without boot files received a block"
fi
mkdir --parents boot/EFI
block="$PWD/boot/EFI/cymenixos/grubenv"
expect_empty_block() {
  "$environment_program" "$PWD/empty_block" "$block"
  if ! cmp empty_block "$block"; then
    fail "$1"
  fi
}
expect_empty_block "an absent block was not written"
inode=$(stat --format %i "$block")
touch --date '2020-01-01' "$block"
time=$(stat --format %y "$block")
expect_empty_block "an empty block changed"
if [ "$(stat --format %y "$block")" != "$time" ]; then
  fail "an empty block was written again"
fi
printf 'next_entry=eac' | dd of="$block" conv=notrunc status=none
expect_empty_block "a block with an entry was not emptied"
if [ "$(stat --format %i "$block")" != "$inode" ]; then
  fail "a block with an entry was replaced instead of overwritten"
fi
truncate --size 0 "$block"
expect_empty_block "a truncated block was not written"

truncate --size 64M system_partition
mkfs.vfat -F 32 system_partition > /dev/null
mcopy -i system_partition empty_block ::/grubenv
if [ -n "$("$repair_program" "$PWD/system_partition" 2>&1)" ]; then
  fail "a sound file system was repaired"
fi
number() {
  od --address-radix n --format "u$2" --skip-bytes "$1" --read-bytes "$2" system_partition |
    tr --delete ' '
}
cluster=$(mshowfat -i system_partition ::/grubenv | sed 's/.*<\([0-9]*\).*/\1/')
sector_bytes=$(number 11 2)
table_start=$(($(number 14 2) * sector_bytes))
table_bytes=$(($(number 36 4) * sector_bytes))
for table in 0 1; do
  head --bytes 4 /dev/zero | dd of=system_partition bs=1 conv=notrunc status=none \
    seek=$((table_start + table * table_bytes + cluster * 4))
done
if fsck.fat -n system_partition > damage; then
  fail "the loss of power left no damage"
fi
grep 'free cluster' damage
"$repair_program" "$PWD/system_partition"
if ! fsck.fat -n system_partition; then
  fail "the damage remains after the repair"
fi
if "$repair_program" "$PWD/absent_partition"; then
  fail "an absent device ends the wait for it"
fi
echo "boot_file_repair: every expectation is met"
