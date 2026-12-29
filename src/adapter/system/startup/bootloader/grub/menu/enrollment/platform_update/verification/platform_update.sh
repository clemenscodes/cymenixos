declared_list="$1"
platform_certificate="$2"
update_file="$3"
work_directory=$(mktemp --directory)
trap 'rm --recursive --force "$work_directory"' EXIT
refuse() {
  echo "error: platform-update: $1" >&2
  exit 1
}
read_integer() {
  od --address-radix n --format "u$2" --skip-bytes "$1" --read-bytes "$2" "$update_file" |
    tr -d ' '
}
length_bytes() {
  printf '\\x%02x\\x%02x' "$(($1 / 256))" "$(($1 % 256))"
}
time_bytes=16
header_bytes=24
certificate_bytes=$(read_integer "$time_bytes" 4)
signature_start=$((time_bytes + header_bytes + 1))
signature_bytes=$((certificate_bytes - header_bytes))
list_start=$((time_bytes + certificate_bytes + 1))
if ! tail --bytes "+$list_start" "$update_file" | cmp --silent - "$declared_list"; then
  refuse "$update_file does not contain the declared platform key"
fi
printf -v update_time '%04d-%02d-%02d %02d:%02d:%02d' "$(read_integer 0 2)" \
  "$(read_integer 2 1)" "$(read_integer 3 1)" "$(read_integer 4 1)" \
  "$(read_integer 5 1)" "$(read_integer 6 1)"
sign-efi-sig-list -t "$update_time" -o PK "$declared_list" "$work_directory/bundle" > /dev/null
{
  printf '%b' "\\x30\\x82$(length_bytes "$((signature_bytes + 15))")"
  printf '%b' '\x06\x09\x2a\x86\x48\x86\xf7\x0d\x01\x07\x02'
  printf '%b' "\\xa0\\x82$(length_bytes "$signature_bytes")"
  tail --bytes "+$signature_start" "$update_file" | head --bytes "$signature_bytes"
} > "$work_directory/signature"
if ! report=$(openssl cms -verify -binary -inform DER -in "$work_directory/signature" \
  -content "$work_directory/bundle" \
  -CAfile "$platform_certificate" -purpose any -out /dev/null 2>&1); then
  refuse "$update_file is not signed by the declared platform key: $report"
fi
