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
  label = flavor: "CymenixOS ${flavor}";
  efi_location = flavor: file: "\\EFI\\cymenixos\\${flavor}\\${file}";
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
  boot_number_text = ''
    boot_numbers=$(
      efibootmgr | awk -F '\t' -v label="$label" '
        /^Boot[0-9A-F][0-9A-F][0-9A-F][0-9A-F]/ {
          name = $1
          sub(/^Boot[0-9A-F]+\*? /, "", name)
          if (name == label) print substr($1, 5, 4)
        }
      '
    )
  '';
  placement_program =
    {
      mount_point,
      menu_path,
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
        + ''
          flavor="${flavor}"
          label="${label flavor}"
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
          loader='${efi_location flavor "kernel.efi"}'
          options="$parameters initrd="'${efi_location flavor "initramfs"}'
          digests=$(sha256sum "$kernel_file" "$image_file" | cut --delimiter ' ' --fields 1)
          stamp="$digests $options"
          if ! find_efi_variables; then
            mkdir --parents "$target_directory"
            cp "$kernel_file" "$target_directory/kernel.efi"
            cp "$image_file" "$target_directory/initramfs"
            echo "firmware-entry: $label without EFI variables, entry at the next activation"
            exit 0
          fi
        ''
        + boot_number_text
        + ''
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
    };
  selection_program =
    flavor:
    writeShellApplication {
      name = "firmware-selection-${flavor}";
      runtimeInputs = [
        efibootmgr
        gawk
      ];
      text = ''
        label="${label flavor}"
      ''
      + boot_number_text
      + ''
        boot_number=""
        while IFS= read -r listed_number; do
          if [ -n "$listed_number" ]; then
            boot_number="$listed_number"
          fi
        done <<< "$boot_numbers"
        if [ -z "$boot_number" ]; then
          echo "error: firmware-selection: no entry $label in the firmware" >&2
          exit 1
        fi
        efibootmgr --quiet --bootnext "$boot_number"
        echo "firmware-selection: $label starts once (Boot$boot_number)"
      '';
    };
  removal_program =
    efi_system_directory: flavors:
    writeShellApplication {
      name = "firmware-entry-removal";
      runtimeInputs = [
        coreutils
        efibootmgr
        gawk
      ];
      text = efi_variable_text + ''
        entry_directory="${efi_system_directory}/EFI/cymenixos"
        if [ ! -d "$entry_directory" ]; then
          exit 0
        fi
        declare -A kept_flavors=(${concatMapStrings (flavor: "[${flavor}]=1 ") flavors})
        if ! find_efi_variables; then
          exit 0
        fi
        shopt -s nullglob
        for flavor_directory in "$entry_directory"/*/; do
          flavor=$(basename "$flavor_directory")
          if [ -z "''${kept_flavors["$flavor"]-}" ]; then
            rm --recursive "$flavor_directory"
            echo "firmware-entry-removal: files of $flavor removed"
          fi
        done
        while IFS=' ' read -r boot_number flavor; do
          if [ -n "$boot_number" ] && [ -z "''${kept_flavors["$flavor"]-}" ]; then
            efibootmgr --quiet --bootnum "$boot_number" --delete-bootnum
            echo "firmware-entry-removal: CymenixOS $flavor removed (Boot$boot_number)"
          fi
        done < <(
          efibootmgr | awk -F '\t' '
            /^Boot[0-9A-F][0-9A-F][0-9A-F][0-9A-F]/ {
              name = $1
              sub(/^Boot[0-9A-F]+\*? /, "", name)
              if (name ~ /^CymenixOS /) print substr($1, 5, 4), substr(name, 11)
            }
          '
        )
        if [ -z "$(ls --almost-all "$entry_directory")" ]; then
          rmdir "$entry_directory"
        fi
      '';
    };
in
{
  entry =
    location: flavor:
    let
      placement = placement_program location flavor;
      selection = selection_program flavor;
    in
    {
      step = process.step "firmware entry ${flavor}" (process.invocation
        "${placement}/bin/firmware-entry-${flavor}"
        [ ]
      ) { };
      selection = "${selection}/bin/firmware-selection-${flavor}";
      initramfs_location = efi_location flavor "initramfs";
    };
  removal =
    efi_system_directory: flavors:
    let
      program = removal_program efi_system_directory flavors;
    in
    process.step "firmware entry removal" (process.invocation
      "${program}/bin/firmware-entry-removal"
      [ ]
    ) { };
}
