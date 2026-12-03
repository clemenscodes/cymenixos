guest_name="$1"
operation="$2"
phase="$3"
moment=""
if [ "$operation/$phase" = "prepare/begin" ]; then
  moment="start"
fi
if [ "$operation/$phase" = "release/end" ]; then
  moment="stop"
fi
if [ -z "$moment" ]; then
  exit 0
fi
definition="$(cat)"
definition_lines="$(xmlstarlet select --text --template \
  --match "/domain" --value-of "name" --nl \
  --match 'devices/hostdev[@type="pci"]/source/address' \
  --value-of 'concat(@domain, " ", @bus, " ", @slot, " ", @function)' --nl \
  <<< "$definition")"
taken_addresses=()
{
  read -r definition_name
  if [ "$definition_name" != "$guest_name" ]; then
    printf 'error: libvirt-guest-hooks: definition names guest %s, expected %s\n' "$definition_name" "$guest_name" >&2
    exit 1
  fi
  while read -r address_domain address_bus address_slot address_function; do
    if [ -n "$address_function" ]; then
      taken_addresses+=("$(printf '%04x:%02x:%02x.%x' "$address_domain" "$address_bus" "$address_slot" "$address_function")")
    fi
  done
} <<< "$definition_lines"
match_devices() {
  local devices_file="$1"
  local device
  local taken_address
  if [ ! -s "$devices_file" ]; then
    return 0
  fi
  while IFS= read -r device; do
    for taken_address in "${taken_addresses[@]}"; do
      if [ "$device" = "$taken_address" ]; then
        return 0
      fi
    done
  done < "$devices_file"
  return 1
}
invoke_hook() {
  local moment_directory="$1$moment"
  local program
  local hook_arguments=()
  local hook_environment=()
  program="$(cat "$moment_directory/program")"
  mapfile -t hook_arguments < "$moment_directory/arguments"
  mapfile -t hook_environment < "$moment_directory/environment"
  env "${hook_environment[@]}" "$program" "${hook_arguments[@]}" "$guest_name"
}
for hook_directory in "$hook_tree"/*/; do
  if [ -e "$hook_directory$moment/program" ]; then
    if match_devices "${hook_directory}devices"; then
      invoke_hook "$hook_directory"
    fi
  fi
done
