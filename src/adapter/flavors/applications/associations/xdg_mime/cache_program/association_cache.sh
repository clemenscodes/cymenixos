program_tree="$1"
if [ -w "$program_tree/share/mime" ]; then
  if [ -d "$program_tree/share/mime/packages" ]; then
    export XDG_DATA_DIRS="$program_tree/share" PKGSYSTEM_ENABLE_FSYNC=0
    update-mime-database "$program_tree/share/mime"
  fi
fi
if [ -w "$program_tree/share/applications" ]; then
  update-desktop-database "$program_tree/share/applications"
fi
