server_root=/var/lib/cups
for entry in "$server_root"/*; do
  if [ -L "$entry" ]; then
    rm --force "$entry"
  fi
done
for configuration_file in /etc/cups/*; do
  entry="$server_root/$(basename "$configuration_file")"
  if [ ! -e "$entry" ]; then
    ln --symbolic "$configuration_file" "$entry"
  fi
done
