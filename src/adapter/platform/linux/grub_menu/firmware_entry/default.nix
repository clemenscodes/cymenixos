{
  packages,
  process,
  load_option,
}:
let
  inherit (packages.lib) concatMapStrings optionalString;
  inherit (packages)
    coreutils
    e2fsprogs
    efibootmgr
    gawk
    util-linux
    writeShellApplication
    ;
  label_prefix = "CymenixOS";
  option_attributes = "1";
  efi_directory_location = flavor: "\\EFI\\cymenixos\\${flavor}";
  space_reserve_bytes = "4194304";
  firmware_listing_text = ''
    list_firmware_entries() {
      efibootmgr | awk -F '\t' '
        /^Boot[0-9A-F][0-9A-F][0-9A-F][0-9A-F]/ {
          name = $1
          sub(/^Boot[0-9A-F]+\*? /, "", name)
          print substr($1, 5, 4) "\t" name
        }
      '
    }
  '';
  placement_program =
    {
      mount_point,
      list_path,
      efi_system_directory,
      file_system,
      file_root,
    }:
    flavor:
    writeShellApplication {
      name = "firmware-entry-${flavor}";
      runtimeInputs = [
        coreutils
        e2fsprogs
        efibootmgr
        file_system
        gawk
        load_option.device_path
        util-linux
      ];
      text =
        load_option.text
        + firmware_listing_text
        + ''
          flavor="${flavor}"
          list="${mount_point}${list_path}"
          flavor_directory="${efi_system_directory}/EFI/cymenixos/$flavor"
          efi_location='${efi_directory_location flavor}'
          if [ ! -f "$list" ]; then
            echo "error: firmware-entry: no list of firmware generations at $list" >&2
            exit 1
          fi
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
          variable_state=""
          if variable_presence; then
            variable_state=present
          fi
          system_location=""
          if [ -z "$boot_location" ] && [ -n "$variable_state" ]; then
            system_source=$(findmnt --noheadings --first-only --nofsroot --output SOURCE \
              --target "${efi_system_directory}")
            system_name=$(basename "$(readlink --canonicalize "$system_source")")
            if ! system_location=$(firmware-device-path "/sys/class/block/$system_name"); then
              path_status=$?
              if [ "$path_status" -ne 3 ]; then
                exit "$path_status"
              fi
              echo "firmware-entry: no device path of the firmware for $system_name," \
                "so $flavor starts through GRUB alone"
              system_location=""
              variable_state=""
            fi
          fi
          declare -A kept_files=()
          declare -A kept_numbers=()
          declare -A firmware_labels=()
          if [ -n "$variable_state" ]; then
            while IFS=$'\t' read -r listed_number listed_label; do
              firmware_labels["$listed_number"]="$listed_label"
            done < <(list_firmware_entries)
          fi
          place_file() {
            local source_file="$1"
            local target_file="$2"
            local needed_bytes available_bytes
            if [ -f "$target_file" ]; then
              return 0
            fi
            needed_bytes=$(stat --format=%s "$source_file")
            available_bytes=$(df --output=avail --block-size=1 "$flavor_directory" | tail -1)
            if [ $((needed_bytes + ${space_reserve_bytes})) -gt "$available_bytes" ]; then
              return 1
            fi
            cp "$source_file" "$target_file.part"
            mv "$target_file.part" "$target_file"
          }
          while read -r number entry_flavor ordinal kernel image parameters; do
            if [ "$entry_flavor" != "$flavor" ]; then
              continue
            fi
            label="${label_prefix} $flavor $ordinal"
            if [ -n "$boot_location" ]; then
              loader_file=$(efi_path "$file_system_root" "$kernel")
              loader_path="$boot_location$(file_node "$loader_file")7FFF0400"
              options="$parameters initrd=$(efi_path "$file_system_root" "$image")"
            else
              mkdir --parents "$flavor_directory"
              kernel_file="${mount_point}$kernel"
              image_file="${mount_point}$image"
              kernel_digest=$(sha256sum "$kernel_file" | cut --delimiter ' ' --fields 1)
              image_digest=$(sha256sum "$image_file" | cut --delimiter ' ' --fields 1)
              kernel_name="''${kernel_digest:0:16}.efi"
              image_name="''${image_digest:0:16}.img"
              room_presence=yes
              if ! place_file "$kernel_file" "$flavor_directory/$kernel_name"; then
                room_presence=""
              elif ! place_file "$image_file" "$flavor_directory/$image_name"; then
                room_presence=""
              fi
              if [ -z "$room_presence" ]; then
                echo "firmware-entry: $label left out, no room on the EFI system partition"
                continue
              fi
              kept_files["$kernel_name"]=1
              kept_files["$image_name"]=1
              loader_path="$system_location$(file_node "$efi_location\\$kernel_name")7FFF0400"
              options="$parameters initrd=$efi_location\\$image_name"
            fi
            if [ -z "$variable_state" ]; then
              echo "firmware-entry: $label without EFI variables, entry at the next activation"
              continue
            fi
            option=$(load_option ${option_attributes} "$label" "$loader_path" "$options")
            present_label="''${firmware_labels["$number"]-}"
            if [ -n "$present_label" ] && [ "''${present_label%% *}" != ${label_prefix} ]; then
              echo "firmware-entry: $label left out, Boot$number is $present_label of another"
              continue
            fi
            if [ "$(variable_bytes "Boot$number")" != "$option" ]; then
              if ! write_variable "Boot$number" "$option"; then
                echo "firmware-entry: $label left out, the firmware refused Boot$number"
                continue
              fi
              echo "firmware-entry: Boot$number starts $label"
            fi
            kept_numbers["$number"]=1
          done < "$list"
          if [ -d "$flavor_directory" ]; then
            shopt -s nullglob
            for flavor_file in "$flavor_directory"/*; do
              file_name=$(basename "$flavor_file")
              if [ -n "''${kept_files["$file_name"]-}" ]; then
                continue
              fi
              rm "$flavor_file"
              case "$file_name" in
              *.efi | *.img)
                echo "firmware-entry: $file_name of $flavor removed"
                ;;
              esac
            done
            if [ -z "$(ls --almost-all "$flavor_directory")" ]; then
              rmdir "$flavor_directory"
            fi
          fi
          if [ -z "$variable_state" ]; then
            exit 0
          fi
          for listed_number in "''${!firmware_labels[@]}"; do
            listed_label="''${firmware_labels["$listed_number"]}"
            read -r listed_prefix listed_flavor _ <<< "$listed_label"
            if [ "$listed_prefix" != ${label_prefix} ] || [ "$listed_flavor" != "$flavor" ]; then
              continue
            fi
            if [ -z "''${kept_numbers["$listed_number"]-}" ]; then
              efibootmgr --quiet --bootnum "$listed_number" --delete-bootnum
              echo "firmware-entry: Boot$listed_number of $listed_label removed"
            fi
          done
        '';
    };
  selection_program =
    flavor: high_byte:
    writeShellApplication {
      name = "firmware-selection-${flavor}";
      runtimeInputs = [
        efibootmgr
        gawk
      ];
      text = firmware_listing_text + ''
        if [ "$#" -ne 1 ]; then
          echo "error: firmware-selection: expected the number of a generation of ${flavor}" >&2
          exit 1
        fi
        ordinal="$1"
        number=$(printf '%02X%02X' ${toString high_byte} $((ordinal % 256)))
        label="${label_prefix} ${flavor} $ordinal"
        listed_label=$(list_firmware_entries | awk -F '\t' -v number="$number" '
          $1 == number { print $2 }
        ')
        if [ "$listed_label" != "$label" ]; then
          echo "error: firmware-selection: no entry $label in the firmware (Boot$number)" >&2
          exit 1
        fi
        efibootmgr --quiet --bootnext "$number"
        echo "firmware-selection: $label starts once (Boot$number)"
      '';
    };
  removal_program =
    {
      efi_system_directory,
      flavors,
      driver_directory_name,
      boot_mount_point,
    }:
    writeShellApplication {
      name = "firmware-entry-removal";
      runtimeInputs = [
        coreutils
        efibootmgr
        gawk
      ];
      text =
        load_option.text
        + firmware_listing_text
        + ''
          entry_directory="${efi_system_directory}/EFI/cymenixos"
          ${
            optionalString (boot_mount_point != efi_system_directory) ''
              boot_memory_directory="${boot_mount_point}/${load_option.memory_location}"
              if [ -d "$boot_memory_directory" ]; then
                rm --recursive "$boot_memory_directory"
                echo "firmware-entry-removal: system in memory removed from ${boot_mount_point}"
              fi
            ''
          }          declare -A kept_flavors=(${
            concatMapStrings (flavor: "[${flavor}]=1 ") flavors
          })
          shopt -s nullglob
          for flavor_directory in "$entry_directory"/*/; do
            flavor=$(basename "$flavor_directory")
            if [ "$flavor" = ${driver_directory_name} ]; then
              continue
            fi
            if [ -z "''${kept_flavors["$flavor"]-}" ]; then
              rm --recursive "$flavor_directory"
              echo "firmware-entry-removal: files of $flavor removed"
            fi
          done
          if variable_presence; then
            while IFS=$'\t' read -r boot_number listed_label; do
              read -r listed_prefix listed_flavor _ <<< "$listed_label"
              if [ "$listed_prefix" != ${label_prefix} ] || [ -z "$listed_flavor" ]; then
                continue
              fi
              if [ -z "''${kept_flavors["$listed_flavor"]-}" ]; then
                efibootmgr --quiet --bootnum "$boot_number" --delete-bootnum
                echo "firmware-entry-removal: Boot$boot_number of $listed_label removed"
              fi
            done < <(list_firmware_entries)
          fi
          if [ -d "$entry_directory" ] && [ -z "$(ls --almost-all "$entry_directory")" ]; then
            rmdir "$entry_directory"
          fi
        '';
    };
in
{
  entry =
    location: flavor: high_byte:
    let
      placement = placement_program location flavor;
      selection = selection_program flavor high_byte;
    in
    {
      step = process.step "firmware entry ${flavor}" (process.invocation
        "${placement}/bin/firmware-entry-${flavor}"
        [ ]
      ) { };
      selection = "${selection}/bin/firmware-selection-${flavor}";
    };
  removal =
    location:
    let
      program = removal_program location;
    in
    process.step "firmware entry removal" (process.invocation
      "${program}/bin/firmware-entry-removal"
      [ ]
    ) { };
}
