if [ "$#" -ne 3 ]; then
  echo "error: grub-listed-image: expected the menu, the directory of its files and the image" >&2
  exit 1
fi
menu_file="$1"
file_directory="$2"
image_file="$3"
work_directory=$(mktemp --directory)
trap 'rm --recursive --force "$work_directory"' EXIT
mkdir "$work_directory/memdisk"
cp "$START_CONFIGURATION" "$work_directory/memdisk/start.cfg"
cp "$menu_file" "$work_directory/memdisk/menu.cfg"
list_entry() {
  digest_line=$(sha256sum)
  printf '%s  %s\n' "${digest_line%% *}" "$1"
}
list_file() {
  menu_path="${2#\(*\)}"
  if [ "$menu_path" = "$2" ] && [ "${menu_path:0:1}" != / ]; then
    echo "error: grub-listed-image: no path in the menu: $2" >&2
    return 1
  fi
  list_entry "$1" < "$file_directory/$menu_path"
}
list_menu() {
  while read -r -a menu_words; do
    case "${menu_words[0]-}" in
    linux)
      parameters="${menu_words[*]:2}"
      case "$parameters" in
      *[\"\'\\\$\;\{\}\#\|\&\<\>]*)
        echo "error: grub-listed-image: GRUB would change the parameters: $parameters" >&2
        return 1
        ;;
      esac
      list_file kernel "${menu_words[1]}"
      printf '%s' "$parameters" | list_entry command_line
      ;;
    initrd)
      for initrd_path in "${menu_words[@]:1}"; do
        list_file initrd "$initrd_path"
      done
      ;;
    multiboot | multiboot2 | module | module2 | linux16 | initrd16 | configfile | source)
      echo "error: grub-listed-image: the list knows no ${menu_words[0]}" >&2
      return 1
      ;;
    esac
  done < "$menu_file"
}
list_menu > "$work_directory/entries"
LC_ALL=C sort --unique "$work_directory/entries" > "$work_directory/memdisk/start.sha256"
tar --create --format=ustar --sort=name --mtime=@0 --owner=0 --group=0 --numeric-owner \
  --mode=0444 --file="$work_directory/memdisk.tar" --directory="$work_directory/memdisk" \
  menu.cfg start.cfg start.sha256
grub-mkimage --output="$image_file" --memdisk="$work_directory/memdisk.tar" "${image_options[@]}"
