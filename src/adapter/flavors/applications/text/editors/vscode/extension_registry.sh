extension_list="$1"
registry_directory="$HOME/.vscode/extensions"
installed_list="$registry_directory/.extensions-immutable.json"
if ! cmp --silent "$extension_list" "$installed_list"; then
  rm --force "$registry_directory/extensions.json" "$registry_directory/.init-default-profile-extensions"
  install --mode=0644 "$extension_list" "$installed_list"
  code --list-extensions > /dev/null
fi
