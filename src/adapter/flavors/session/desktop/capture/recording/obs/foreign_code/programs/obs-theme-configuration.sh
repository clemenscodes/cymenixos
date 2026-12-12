theme="$1"
selection="$2"
configuration="$HOME/.config/obs-studio/user.ini"
replacement="$configuration.replacement"
if [ "$selection" = absence ] && [ ! -e "$configuration" ]; then
  exit 0
fi
mkdir --parents "$(dirname "$configuration")"
touch "$configuration"
awk -v theme="$theme" -v selection="$selection" '
  /^\[/ {
    if (appearance && selection == "presence" && !theme_line) {
      print "Theme=" theme
      theme_line = 1
    }
    appearance = ($0 == "[Appearance]")
  }
  appearance && /^Theme=/ {
    if (selection == "presence" && !theme_line) {
      print "Theme=" theme
      theme_line = 1
    }
    if (selection == "presence" || $0 == "Theme=" theme) {
      next
    }
  }
  { print }
  END {
    if (selection == "presence" && !theme_line) {
      if (!appearance) {
        print "[Appearance]"
      }
      print "Theme=" theme
    }
  }
' "$configuration" > "$replacement"
mv --force "$replacement" "$configuration"
