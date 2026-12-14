program_tree="$1"
for theme_directory in "$program_tree"/share/icons/*; do
  if [ -d "$theme_directory" ]; then
    if [ ! -w "$theme_directory" ]; then
      if [ -L "$theme_directory" ]; then
        if [ ! -r "$theme_directory/icon-theme.cache" ]; then
          theme_source="$(readlink --canonicalize "$theme_directory")"
          rm "$theme_directory"
          mkdir --parents "$theme_directory"
          ln --symbolic "$theme_source"/* "$theme_directory/"
        fi
      fi
    fi
    if [ -w "$theme_directory" ]; then
      rm --force "$theme_directory/icon-theme.cache"
      gtk-update-icon-cache --ignore-theme-index "$theme_directory"
    fi
  fi
done
