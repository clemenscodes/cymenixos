{ packages }:
let
  inherit (packages)
    coreutils
    efibootmgr
    gawk
    util-linux
    writeShellApplication
    ;
in
{
  mount_point,
  menu_path,
  efi_system_directory,
}:
writeShellApplication {
  name = "firmware-entry";
  runtimeInputs = [
    coreutils
    efibootmgr
    gawk
    util-linux
  ];
  text = ''
    flavor="$1"
    menu="${mount_point}${menu_path}"
    efi_directory="${efi_system_directory}"
    entry_identifier=""
    kernel=""
    parameters=""
    image=""
    while IFS= read -r raw_line; do
      line="''${raw_line#"''${raw_line%%[![:space:]]*}"}"
      case "$line" in
      "menuentry "*" --id $flavor-"*" {")
        if [ -z "$entry_identifier" ]; then
          entry_identifier="''${line##* --id }"
          entry_identifier="''${entry_identifier%% *}"
        fi
        ;;
      "linux "*)
        if [ -n "$entry_identifier" ] && [ -z "$kernel" ]; then
          read -r _ kernel parameters <<< "$line"
        fi
        ;;
      "if ! initrd "*)
        if [ -n "$kernel" ] && [ -z "$image" ]; then
          images="''${line#if ! initrd }"
          images="''${images%; then}"
          read -r image _ <<< "$images"
        fi
        ;;
      esac
    done < "$menu"
    if [ -z "$kernel" ] || [ -z "$image" ]; then
      echo "error: firmware-entry: no entry of the flavor $flavor in $menu" >&2
      exit 1
    fi
    kernel_file="${mount_point}$kernel"
    image_file="${mount_point}$image"
    target_directory="$efi_directory/EFI/cymenixos/$flavor"
    stamp_file="$target_directory/entry"
    label="CymenixOS $flavor"
    separator="\\"
    efi_path="''${separator}EFI''${separator}cymenixos''${separator}$flavor''${separator}"
    loader="''${efi_path}kernel.efi"
    options="$parameters initrd=''${efi_path}initramfs"
    digests=$(sha256sum "$kernel_file" "$image_file" | cut --delimiter ' ' --fields 1)
    stamp="$digests $options"
    boot_numbers=$(
      efibootmgr | awk -F '\t' -v label="$label" '
        /^Boot[0-9A-F][0-9A-F][0-9A-F][0-9A-F]/ {
          name = $1
          sub(/^Boot[0-9A-F]+\*? /, "", name)
          if (name == label) print substr($1, 5, 4)
        }
      '
    )
    if [ -n "$boot_numbers" ] && [ -f "$stamp_file" ] &&
      [ "$(cat "$stamp_file")" = "$stamp" ]; then
      exit 0
    fi
    mkdir --parents "$target_directory"
    cp "$kernel_file" "$target_directory/kernel.efi"
    cp "$image_file" "$target_directory/initramfs"
    while IFS= read -r boot_number; do
      if [ -n "$boot_number" ]; then
        efibootmgr --quiet --bootnum "$boot_number" --delete-bootnum
      fi
    done <<< "$boot_numbers"
    partition_source=$(findmnt --noheadings --output SOURCE --target "$efi_directory")
    partition_name=$(basename "$partition_source")
    disk_name=$(lsblk --noheadings --nodeps --output PKNAME "$partition_source")
    partition_number=$(cat "/sys/class/block/$partition_name/partition")
    efibootmgr --quiet --create-only --disk "/dev/$disk_name" \
      --part "$partition_number" --label "$label" --loader "$loader" \
      --unicode "$options"
    printf '%s' "$stamp" > "$stamp_file"
    echo "firmware-entry: $label starts $entry_identifier"
  '';
}
