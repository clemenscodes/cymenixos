secrets_file="$1"
extraction="$2"
destination="$3"
owner="$4"
mode="$5"
if [ "$#" -ge 6 ]; then
  ssh_key_file="$6"
  if [ -f "$ssh_key_file" ]; then
    identities="$(ssh-to-age -private-key -i "$ssh_key_file")"
    if [ -f "$SOPS_AGE_KEY_FILE" ]; then
      identities="$(printf '%s\n%s\n' "$(cat "$SOPS_AGE_KEY_FILE")" "$identities")"
    fi
    SOPS_AGE_KEY="$identities"
    export SOPS_AGE_KEY
    unset SOPS_AGE_KEY_FILE
  else
    echo "decrypt_secret: the SSH key $ssh_key_file is absent, so the key of age alone decrypts $destination" >&2
  fi
fi
temporary_destination="$destination.decryption"
mkdir --parents "$(dirname "$destination")"
rm --force "$temporary_destination"
umask 0277
sops --decrypt --extract "$extraction" --output "$temporary_destination" "$secrets_file"
chown "$owner" "$temporary_destination"
chmod "$mode" "$temporary_destination"
mv --force "$temporary_destination" "$destination"
