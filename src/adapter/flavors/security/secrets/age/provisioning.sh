encrypted_file="$1"
destination="$2"
mode="$3"
if [ -e "$destination" ]; then
  chown 0:0 "$destination"
  chmod "$mode" "$destination"
  echo "provision_secret: $destination retained, owned by root with mode $mode" >&2
  exit 0
fi
temporary_destination="$destination.provisioning"
mkdir --parents "$(dirname "$destination")"
rm --force "$temporary_destination"
umask 0277
echo "provision_secret: $destination is decrypted from $encrypted_file" >&2
"$DECRYPTION_PROGRAM" "$encrypted_file" --output "$temporary_destination"
chown 0:0 "$temporary_destination"
chmod "$mode" "$temporary_destination"
mv --force "$temporary_destination" "$destination"
echo "provision_secret: $destination written"
