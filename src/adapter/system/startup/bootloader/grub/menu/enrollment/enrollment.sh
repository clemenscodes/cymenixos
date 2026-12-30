database_list="$1"
exchange_list="$2"
platform_file="$3"
efi_loader="$4"
certificates=("${@:5}")
variable_directory=/sys/firmware/efi/efivars
global_guid=8be4df61-93ca-11d2-aa0d-00e098032b8c
database_guid=d719b2cb-3d3a-4596-a3bc-dad00e67656f
factory_variable=$variable_directory/SecureBootSetup-7b59104a-c00d-4158-87ff-f04d6396a915
measurement_log=/sys/kernel/security/tpm0/binary_bios_measurements
refuse() {
  echo "error: key-enrollment: $1; nothing is written" >&2
  exit 1
}
read_byte() {
  od --skip-bytes "$2" --read-bytes 1 --format u1 --address-radix n "$1" | tr -d ' '
}
setup_variable=$variable_directory/SetupMode-$global_guid
if [ ! -f "$setup_variable" ]; then
  exit 0
fi
if [ "$(read_byte "$setup_variable" 4)" != 1 ]; then
  exit 0
fi
if [ -n "$efi_loader" ]; then
  loader_presence=""
  verification_texts=""
  for certificate in "${certificates[@]}"; do
    if verification_text=$(sbverify --cert "$certificate" "$efi_loader" 2>&1); then
      loader_presence=yes
    else
      verification_texts="$verification_texts $certificate: $verification_text"
    fi
  done
  if [ -z "$loader_presence" ]; then
    refuse "no certificate of db verifies $efi_loader, so the firmware would refuse its own start:$verification_texts"
  fi
fi
if [ -f "$factory_variable" ] && [ "$(read_byte "$factory_variable" 6)" = 1 ]; then
  refuse "the firmware installs the keys of its vendor at its next start, since its Factory Key Provision is on"
fi
if [ ! -r "$measurement_log" ]; then
  refuse "the firmware offers no log of the drivers it started, $measurement_log"
fi
if ! driver_text=$(driver-digests "$measurement_log"); then
  refuse "the log of the drivers is not readable"
fi
database_text=$(od --address-radix n --format x1 --output-duplicates "$database_list" | tr -d ' \n')
absent_drivers=""
for driver_digest in $driver_text; do
  if [[ "$database_text" != *"$driver_digest"* ]]; then
    absent_drivers+=" $driver_digest"
  fi
done
if [ -n "$absent_drivers" ]; then
  refuse "db lacks the digest of a driver that a device, such as a graphics card, brings with it:$absent_drivers"
fi
work_directory=$(mktemp --directory /run/key-enrollment.XXXXXX)
release() {
  if [ -f "$work_directory/setup.key" ]; then
    shred --remove "$work_directory/setup.key"
  fi
  rm --recursive --force "$work_directory"
}
trap release EXIT
platform_list=$work_directory/PK.esl
if [ "${platform_file##*.}" = esl ]; then
  cp "$platform_file" "$platform_list"
else
  time_bytes=16
  signature_bytes=$(od --skip-bytes "$time_bytes" --read-bytes 4 --format u4 --endian little \
    --address-radix n "$platform_file" | tr -d ' ')
  tail --bytes "+$((time_bytes + signature_bytes + 1))" "$platform_file" > "$platform_list"
fi
platform_variable=$variable_directory/PK-$global_guid
if [ -f "$platform_variable" ] && tail --bytes +5 "$platform_variable" | cmp --silent - "$platform_list"; then
  refuse "the firmware is in Setup Mode although it has the declared PK"
fi
echo "key-enrollment: the firmware is in Setup Mode, so db, KEK and PK are written" >&2
openssl req -new -x509 -newkey rsa:2048 -nodes -subj /CN=setup -days 1 \
  -keyout "$work_directory/setup.key" -out "$work_directory/setup.pem"
sign_list() {
  update_time=$(date --utc '+%Y-%m-%d %H:%M:%S')
  sign-efi-sig-list -t "$update_time" -k "$work_directory/setup.key" \
    -c "$work_directory/setup.pem" "$1" "$2" "$work_directory/$1.auth" > /dev/null
}
write_update() {
  {
    printf '\x27\x00\x00\x00'
    cat "$2"
  } > "$work_directory/variable"
  if ! dd if="$work_directory/variable" of="$1" bs=1M count=1 iflag=fullblock status=none; then
    echo "error: key-enrollment: the firmware refused $(basename "$1")" >&2
    exit 1
  fi
}
write_variable() {
  variable_name="$1"
  variable_file=$variable_directory/$variable_name-$2
  if [ -f "$variable_file" ]; then
    if tail --bytes +5 "$variable_file" | cmp --silent - "$3"; then
      echo "key-enrollment: $variable_name already has the declared keys" >&2
      return 0
    fi
    chattr -i "$variable_file"
  fi
  write_update "$variable_file" "$4"
}
prove_variable() {
  if ! tail --bytes +5 "$variable_directory/$1-$2" | cmp --silent - "$3"; then
    echo "error: key-enrollment: the firmware states another $1 than the declared one" >&2
    exit 1
  fi
}
sign_list db "$database_list"
write_variable db "$database_guid" "$database_list" "$work_directory/db.auth"
sign_list KEK "$exchange_list"
write_variable KEK "$global_guid" "$exchange_list" "$work_directory/KEK.auth"
prove_variable db "$database_guid" "$database_list"
prove_variable KEK "$global_guid" "$exchange_list"
if [ "${platform_file##*.}" = esl ]; then
  sign_list PK "$platform_file"
  platform_file=$work_directory/PK.auth
fi
write_update "$platform_variable" "$platform_file"
prove_variable PK "$global_guid" "$platform_list"
echo "key-enrollment: db, KEK and PK are written and read back" >&2
