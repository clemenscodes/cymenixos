package_directory="$1"
state_directory="/var/lib/libvirt"
for definition_directory in "qemu/networks" "nwfilter"; do
  mkdir --parents "$state_directory/$definition_directory"
  for definition in "$package_directory/var/lib/libvirt/$definition_directory"/*.xml; do
    target="$state_directory/$definition_directory/$(basename "$definition")"
    if [ ! -e "$target" ]; then
      install --mode=0600 "$definition" "$target"
    fi
  done
done
