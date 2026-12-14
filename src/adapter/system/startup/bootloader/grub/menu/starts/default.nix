{ packages, load_option }:
let
  inherit (packages)
    coreutils
    gawk
    gnugrep
    gnused
    lib
    util-linux
    writeShellApplication
    ;
  inherit (lib) concatMapStrings escapeShellArg;
  flavor_entry = flavor: "[${escapeShellArg flavor}]=1 ";
in
{
  mount_point,
  menu_path,
  efi_loader,
  firmware_flavors,
  firmware_list_path,
  file_system,
  file_root,
}:
let
  flavor_entries = concatMapStrings flavor_entry firmware_flavors;
in
writeShellApplication {
  name = "boot-starts";
  runtimeInputs = [
    coreutils
    file_system
    gawk
    gnugrep
    gnused
    util-linux
  ];
  text = load_option.text + ''
    menu="${mount_point}${menu_path}"
    case "''${1-}" in
    directory)
      printf '%s\n' "${mount_point}${dirOf menu_path}"
      exit 0
      ;;
    default)
      awk '
        /^menuentry .*--id default / { inside = 1; kind = "grub"; next }
        inside && /^ *bootnext / { kind = "firmware" }
        inside && /^ *}/ { print kind; exit }
      ' "$menu"
      exit 0
      ;;
    esac
    tab=$'\t'
    start_mode=""
    start_kind=""
    start_image=""
    start_init=""
    start_record=""
    if [ "''${1-}" = start ]; then
      start_mode=start
      start_kind=firmware
      read -r -a start_words < /proc/cmdline
      for start_word in "''${start_words[@]}"; do
        case "$start_word" in
        BOOT_IMAGE=*)
          start_kind=grub
          start_image="''${start_word#BOOT_IMAGE=}"
          ;;
        init=*)
          start_init="$start_word"
          ;;
        esac
      done
    fi
    init_presence() {
      if [ -z "$start_init" ]; then
        return 1
      fi
      grep --quiet --word-regexp --fixed-strings -- "$start_init" <<< "$1"
    }
    loader_file=${if efi_loader == null then "\"\"" else efi_loader}
    if [ -z "$loader_file" ]; then
      echo "error: boot-starts: this GRUB is no EFI application the firmware measures" >&2
      exit 1
    fi
    kernel=""
    declare -A firmware_flavors=(${flavor_entries})
    declare -A listed_flavors=()
    firmware_lines=""
    older_firmware_lines=""
    firmware_list="${mount_point}${firmware_list_path}"
    if [ "''${#firmware_flavors[@]}" -gt 0 ] && [ -f "$firmware_list" ]; then
      boot_location=""
      file_system_root="${file_root}"
      if location_text=$(firmware-file-system "${mount_point}"); then
        boot_location="$location_text"
      else
        location_status=$?
        if [ "$location_status" -ne 3 ]; then
          exit "$location_status"
        fi
      fi
      while read -r _ list_flavor _ list_kernel list_image list_parameters; do
        if [ -z "''${firmware_flavors["$list_flavor"]-}" ]; then
          continue
        fi
        older_presence=""
        if [ -n "$start_mode" ]; then
          if [ "$start_kind" != firmware ] || ! init_presence "$list_parameters"; then
            continue
          fi
        elif [ -n "''${listed_flavors["$list_flavor"]-}" ]; then
          older_presence=yes
        fi
        listed_flavors["$list_flavor"]=1
        list_kernel_file="${mount_point}$list_kernel"
        list_image_file="${mount_point}$list_image"
        if [ -n "$boot_location" ]; then
          list_location=$(efi_path "$file_system_root" "$list_image")
        else
          list_image_digest=$(sha256sum "$list_image_file" | cut --delimiter ' ' --fields 1)
          list_location="\\EFI\\cymenixos\\$list_flavor\\''${list_image_digest:0:16}.img"
        fi
        record="firmware$tab$list_kernel$tab$list_kernel_file''${tab}none$tab$list_image_file"
        record+="$tab$list_parameters initrd=$list_location"
        if [ -n "$older_presence" ]; then
          older_firmware_lines+="$record"$'\n'
        else
          firmware_lines+="$record"$'\n'
        fi
        if [ -n "$start_mode" ]; then
          start_record="$record"
        fi
      done < "$firmware_list"
    fi
    group_stack=()
    group_names=()
    declare -A group_starts=()
    declare -A seen_starts=()
    while IFS= read -r raw_line; do
      line="''${raw_line#"''${raw_line%%[![:space:]]*}"}"
      case "$line" in
      "submenu "*"{")
        group_stack+=("''${line%% --id*}")
        ;;
      "menuentry "*"{")
        group_stack+=(entry)
        ;;
      "}")
        if [ "''${#group_stack[@]}" -gt 0 ]; then
          unset 'group_stack[-1]'
        fi
        ;;
      "linux "*)
        read -r _ kernel parameters <<< "$line"
        if [ "''${kernel##*/}" = refused ]; then
          kernel=""
        fi
        ;;
      "if ! initrd "*)
        if [ -z "$kernel" ]; then
          continue
        fi
        images=''${line#if ! initrd }
        images=''${images%; then}
        read -r -a image_list <<< "$images"
        if [ "''${#image_list[@]}" -ne 1 ]; then
          echo "error: boot-starts: $kernel loads several initramfs files" >&2
          exit 1
        fi
        kernel_file="${mount_point}''${kernel#"${file_root}"}"
        image_file="${mount_point}''${image_list[0]#"${file_root}"}"
        record="grub$tab$kernel$tab$loader_file $kernel_file''${tab}zero$tab$image_file"
        record+="''${tab}BOOT_IMAGE=$kernel $parameters"
        kernel_name="$kernel"
        kernel=""
        if [ "$start_kind" = grub ] && [ "$kernel_name" = "$start_image" ] &&
          init_presence "$parameters"; then
          start_record="$record"
        fi
        if [ -n "''${seen_starts["$record"]-}" ]; then
          continue
        fi
        seen_starts["$record"]=1
        group_name=top
        for group_entry in "''${group_stack[@]}"; do
          if [ "$group_entry" != entry ]; then
            group_name="$group_entry"
          fi
        done
        if [ -z "''${group_starts["$group_name"]-}" ]; then
          group_names+=("$group_name")
          group_starts["$group_name"]=""
        fi
        group_starts["$group_name"]+="$record"$'\n'
        ;;
      esac
    done < "$menu"
    if [ -n "$start_mode" ]; then
      printf '%s\n' "''${start_record:-$start_kind}"
      exit 0
    fi
    printf '%s' "$firmware_lines"
    if [ -n "''${group_starts[top]-}" ]; then
      printf '%s' "''${group_starts[top]}"
    fi
    printf '%s' "$older_firmware_lines"
    round=1
    remaining=1
    while [ "$remaining" -eq 1 ]; do
      remaining=0
      for group_name in "''${group_names[@]}"; do
        if [ "$group_name" = top ]; then
          continue
        fi
        start_line=$(sed --quiet "''${round}p" <<< "''${group_starts["$group_name"]}")
        if [ -n "$start_line" ]; then
          printf '%s\n' "$start_line"
          remaining=1
        fi
      done
      round=$(( round + 1 ))
    done
  '';
}
