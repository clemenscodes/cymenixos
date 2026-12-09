encrypted_file="$1"
destination="$2"
mode="$3"
if [ -e "$destination" ]; then
  exit 0
fi
identity_directory="$(mktemp --directory)"
trap 'rm --recursive --force "$identity_directory"' EXIT
identity_file="$identity_directory/identities.txt"
if [ -n "${PROVISIONING_IDENTITY_FILE:-}" ]; then
  identity_file="$PROVISIONING_IDENTITY_FILE"
else
  echo "provision_secret: $destination needs a card: the PIV of the card whose recipient" \
    "$encrypted_file names asks for its PIV PIN, not the FIDO2 PIN, and for a touch where" \
    "its touch policy demands one" >&2
  listing="$(age-plugin-yubikey --list-all)"
  detail_pattern='s/^#[[:space:]]*\(Serial:.*\|Name:.*\|PIN policy:.*\|Touch policy:.*\)$/\1/p'
  sed --quiet "$detail_pattern" <<< "$listing" | while IFS= read -r detail; do
    echo "provision_secret: offered to age: $detail" >&2
  done
  slot_pattern='s/^#[[:space:]]*Serial: \([0-9]*\), Slot: \([0-9]*\)$/\1 \2/p'
  slots="$(sed --quiet "$slot_pattern" <<< "$listing")"
  if [ -z "$slots" ]; then
    echo "provision_secret: no card with a key of age is inserted" >&2
    exit 1
  fi
  while read -r serial slot; do
    age-plugin-yubikey --identity --serial "$serial" --slot "$slot" |
      grep "^AGE-PLUGIN-YUBIKEY-" >> "$identity_file"
  done <<< "$slots"
fi
temporary_destination="$destination.provisioning"
mkdir --parents "$(dirname "$destination")"
rm --force "$temporary_destination"
umask 0277
rage --decrypt --identity "$identity_file" --output "$temporary_destination" "$encrypted_file"
chown 0:0 "$temporary_destination"
chmod "$mode" "$temporary_destination"
mv --force "$temporary_destination" "$destination"
echo "provision_secret: $destination placed"
