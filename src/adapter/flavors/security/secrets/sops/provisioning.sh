encrypted_file="$1"
destination="$2"
mode="$3"
if [ -e "$destination" ]; then
  exit 0
fi
temporary_destination="$destination.provisioning"
mkdir --parents "$(dirname "$destination")"
rm --force "$temporary_destination"
umask 0277
if [ -n "${PROVISIONING_IDENTITY_FILE:-}" ]; then
  rage --decrypt --identity "$PROVISIONING_IDENTITY_FILE" \
    --output "$temporary_destination" "$encrypted_file"
else
  echo "provision_secret: $destination needs a card: the PIV of every card of the person races" \
    "for $encrypted_file, the card plugged in here and every card forwarded here, each asking" \
    "for its PIV PIN, not the FIDO2 PIN, on the machine of the card" >&2
  cymenixos card decryption "$encrypted_file" > "$temporary_destination"
fi
chown 0:0 "$temporary_destination"
chmod "$mode" "$temporary_destination"
mv --force "$temporary_destination" "$destination"
echo "provision_secret: $destination placed"
