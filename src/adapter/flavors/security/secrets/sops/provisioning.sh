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
  echo "provision_secret: $destination needs a card, insert it and enter its PIN" >&2
  slot_pattern='s/^#[[:space:]]*Serial: \([0-9]*\), Slot: \([0-9]*\)$/\1 \2/p'
  slots="$(age-plugin-yubikey --list-all | sed --quiet "$slot_pattern")"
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
age --decrypt --identity "$identity_file" --output "$temporary_destination" "$encrypted_file"
chown 0:0 "$temporary_destination"
chmod "$mode" "$temporary_destination"
mv --force "$temporary_destination" "$destination"
echo "provision_secret: $destination placed"
