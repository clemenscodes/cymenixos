set -euo pipefail
measurement="$1"
image="$2"
creation="$3"
addition="$4"
removal="$5"

fail() {
  printf 'error: flash_measurement: %s\n' "$1" >&2
  exit 1
}

card_keys() {
  local digest
  local secret
  digest=$(sh "$measurement" "$1")
  for secret in first_card second_card; do
    printf 'passphrase\n%s\n%s' "$secret" "$digest" | sha256sum | cut --characters 1-64
  done
}

slot_count() {
  cryptsetup luksDump "$1" | grep --count '^  [0-9]*: luks2$'
}

expect_opening() {
  local key
  while read -r key; do
    if ! cryptsetup open --test-passphrase --key-file <(printf '%s' "$key") volume; then
      fail "a card does not open the volume with $1"
    fi
  done < <(card_keys "$1")
}

expect_closure() {
  local key
  while read -r key; do
    if cryptsetup open --test-passphrase --key-file <(printf '%s' "$key") volume \
      2> closure.log; then
      fail "a card opens the volume with $1"
    fi
  done < <(card_keys "$1")
}

expect_slots() {
  local count
  count=$(slot_count volume)
  if [ "$count" -ne "$1" ]; then
    cryptsetup luksDump volume >&2
    fail "the volume has $count slots instead of $1"
  fi
}

change_code() {
  cp "$image" "$1"
  printf '%s' "$2" | dd of="$1" bs=1 seek=8388608 conv=notrunc status=none
}

change_code former.rom former
change_code new.rom new
change_code foreign.rom foreign
truncate --size 64M volume
card_keys former.rom > former_keys
card_keys new.rom > new_keys

"$creation" volume "" former_keys
expect_slots 2
expect_opening former.rom
expect_closure new.rom
expect_closure foreign.rom

if "$addition" volume < new_keys; then
  fail "a key that opens nothing adds a slot"
fi
expect_slots 2
if cat new_keys <(echo) former_keys | "$removal" volume; then
  fail "the former firmware is removed before the new one opens the volume"
fi
expect_slots 2
expect_opening former.rom

cat former_keys new_keys | "$addition" volume
expect_slots 4
expect_opening former.rom
expect_opening new.rom
expect_closure foreign.rom
cat former_keys new_keys | "$addition" volume
expect_slots 4

if cat new_keys <(echo) new_keys | "$removal" volume; then
  fail "a valid key is removed"
fi
if "$removal" volume < new_keys; then
  fail "a removal without a former key succeeds"
fi
expect_slots 4

cat new_keys <(echo) former_keys | "$removal" volume
expect_slots 2
expect_opening new.rom
expect_closure former.rom
expect_closure foreign.rom
printf 'flash_measurement: a change admits the new firmware before it removes the former one\n'
