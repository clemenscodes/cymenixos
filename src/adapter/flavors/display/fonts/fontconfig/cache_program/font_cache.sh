program_tree="$1"
if [ -d "$program_tree/share/fonts" ]; then
  find "$program_tree/share/fonts" -type d -exec touch --no-dereference \
    --date=@1 '{}' '+'
  font_root="$TMPDIR/font-root"
  mkdir --parents "$font_root/etc/fonts"
  ln --symbolic "$program_tree" "$font_root/usr"
  mkdir --parents "$font_root$FONT_CACHE"
  cp "$FONT_CONFIGURATION" "$font_root/etc/fonts/fonts.conf"
  HOME="$TMPDIR" FONTCONFIG_FILE="$font_root/etc/fonts/fonts.conf" \
    fc-cache --sysroot "$font_root"
fi
