density="$1"
width="$2"
height="$3"
locale="$4"
time_zone="$5"
property_file="/var/lib/waydroid/waydroid_base.prop"
replace_property() {
  local property_name="$1"
  local property_value="$2"
  if [ -n "$property_value" ]; then
    sed --in-place "/^${property_name//./\\.}=/d" "$property_file"
    printf '%s=%s\n' "$property_name" "$property_value" >> "$property_file"
  fi
}
if [ -f "$property_file" ]; then
  waydroid upgrade --offline
  replace_property "ro.sf.lcd_density" "$density"
  replace_property "persist.waydroid.width" "$width"
  replace_property "persist.waydroid.height" "$height"
  replace_property "persist.sys.locale" "$locale"
  replace_property "persist.sys.timezone" "$time_zone"
fi
exec waydroid container start
