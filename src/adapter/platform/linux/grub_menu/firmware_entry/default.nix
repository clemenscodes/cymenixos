{ packages, process }:
let
  inherit (packages.lib) concatMapStrings;
  inherit (packages)
    coreutils
    efibootmgr
    gawk
    util-linux
    writeShellApplication
    ;
  label_prefix = "CymenixOS";
  efi_directory_location = flavor: "\\EFI\\cymenixos\\${flavor}";
  space_reserve_bytes = "4194304";
  efi_variable_text = ''
    find_efi_variables() {
      local variable_directory=/sys/firmware/efi/efivars
      if [ ! -d "$variable_directory" ]; then
        return 1
      fi
      if [ -z "$(ls --almost-all "$variable_directory")" ]; then
        return 1
      fi
      return 0
    }
  '';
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
    }:
    flavor:
    writeShellApplication {
      name = "firmware-entry-${flavor}";
      runtimeInputs = [
        coreutils
        efibootmgr
        gawk
        util-linux
      ];
      text =
        efi_variable_text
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
          variable_presence=yes
          if ! find_efi_variables; then
            variable_presence=""
          fi
          mkdir --parents "$flavor_directory"
          declare -A kept_files=()
          declare -A kept_numbers=()
          declare -A firmware_labels=()
          if [ -n "$variable_presence" ]; then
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
            if [ -z "$variable_presence" ]; then
              echo "firmware-entry: $label without EFI variables, entry at the next activation"
              continue
            fi
            loader="$efi_location\\$kernel_name"
            options="$parameters initrd=$efi_location\\$image_name"
            stamp="$label $kernel_name $image_name $options"
            stamp_file="$flavor_directory/Boot$number"
            kept_numbers["$number"]=1
            if [ "''${firmware_labels["$number"]-}" = "$label" ] && [ -f "$stamp_file" ] &&
              [ "$(cat "$stamp_file")" = "$stamp" ]; then
              continue
            fi
            if [ -n "''${firmware_labels["$number"]-}" ]; then
              efibootmgr --quiet --bootnum "$number" --delete-bootnum
            fi
            partition_source=$(findmnt --noheadings --output SOURCE --target "$flavor_directory")
            partition_name=$(basename "$partition_source")
            disk_name=$(lsblk --noheadings --nodeps --output PKNAME "$partition_source")
            partition_number=$(cat "/sys/class/block/$partition_name/partition")
            if ! efibootmgr --quiet --create-only --bootnum "$number" \
              --disk "/dev/$disk_name" --part "$partition_number" --label "$label" \
              --loader "$loader" --unicode "$options"; then
              echo "firmware-entry: $label left out, the firmware refused Boot$number"
              rm --force "$stamp_file"
              continue
            fi
            printf '%s' "$stamp" > "$stamp_file"
            echo "firmware-entry: Boot$number starts $label"
          done < "$list"
          shopt -s nullglob
          for flavor_file in "$flavor_directory"/*; do
            file_name=$(basename "$flavor_file")
            case "$file_name" in
            Boot*)
              if [ -z "''${kept_numbers["''${file_name#Boot}"]-}" ]; then
                rm "$flavor_file"
              fi
              ;;
            *)
              if [ -z "''${kept_files["$file_name"]-}" ]; then
                rm "$flavor_file"
                echo "firmware-entry: $file_name of $flavor removed"
              fi
              ;;
            esac
          done
          if [ -z "$variable_presence" ]; then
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
    }:
    writeShellApplication {
      name = "firmware-entry-removal";
      runtimeInputs = [
        coreutils
        efibootmgr
        gawk
      ];
      text =
        efi_variable_text
        + firmware_listing_text
        + ''
          entry_directory="${efi_system_directory}/EFI/cymenixos"
          if [ ! -d "$entry_directory" ]; then
            exit 0
          fi
          declare -A kept_flavors=(${concatMapStrings (flavor: "[${flavor}]=1 ") flavors})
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
          if find_efi_variables; then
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
          if [ -z "$(ls --almost-all "$entry_directory")" ]; then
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
