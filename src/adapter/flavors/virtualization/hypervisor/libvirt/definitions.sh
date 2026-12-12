package_directory="$1"
filter_directory="/var/lib/libvirt/nwfilter"
mkdir --parents "$filter_directory"
for definition in "$package_directory/var/lib/libvirt/nwfilter"/*.xml; do
  target="$filter_directory/$(basename "$definition")"
  if [ ! -e "$target" ]; then
    install --mode=0600 "$definition" "$target"
  fi
done
