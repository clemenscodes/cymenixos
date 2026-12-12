if pidof hyprlock > /dev/null; then
  exit 0
fi
wallpapers="@wallpapers@"
wallpaper=""
if [ -n "$wallpapers" ]; then
  if [ -d "$HOME/$wallpapers" ]; then
    wallpaper="$(find "$HOME/$wallpapers" -mindepth 1 -maxdepth 1 -type f | shuf --head-count 1)"
  fi
fi
configuration="$XDG_RUNTIME_DIR/hyprlock.conf"
sed --expression "s|@wallpaper@|$wallpaper|" "@configuration@" > "$configuration"
exec hyprlock --config "$configuration" --grace @grace@
