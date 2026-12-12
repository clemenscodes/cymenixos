{
  packages,
  process,
  load_option,
}:
let
  inherit (packages.lib) escapeShellArgs;
  inherit (packages)
    coreutils
    e2fsprogs
    util-linux
    writeShellApplication
    ;
  label_prefix = "CymenixOS driver";
  number_base = "0xC000";
  option_attributes = "3";
  directory_name = "drivers";
  efi_location = "\\EFI\\cymenixos\\${directory_name}";
  placement_name = "firmware driver placement";
  registration_name = "firmware driver registration";
  placement_program =
    { directory, images }:
    writeShellApplication {
      name = "firmware-driver-placement";
      runtimeInputs = [ coreutils ];
      text = ''
        directory="${directory}"
        images=(${escapeShellArgs images})
        mkdir --parents "$directory"
        for image in "''${images[@]}"; do
          name=$(basename "$image")
          target="$directory/$name"
          origin_file="$directory/$name.origin"
          if [ -f "$target" ] && [ -f "$origin_file" ] &&
            [ "$(cat "$origin_file")" = "$image" ]; then
            continue
          fi
          cp "$image" "$target.part"
          mv "$target.part" "$target"
          printf '%s' "$image" > "$origin_file"
          echo "firmware-driver: $name placed"
        done
      '';
    };
  registration_program =
    { directory, images }:
    writeShellApplication {
      name = "firmware-driver-registration";
      runtimeInputs = [
        coreutils
        load_option.device_path
        e2fsprogs
        util-linux
      ];
      text = load_option.text + ''
        directory="${directory}"
        images=(${escapeShellArgs images})
        if [ ! -d "$directory" ]; then
          exit 0
        fi
        declare -A kept_names=()
        for image in "''${images[@]}"; do
          kept_names["$(basename "$image")"]=1
        done
        variable_state=""
        if variable_presence; then
          variable_state=present
        elif [ "''${#images[@]}" -gt 0 ]; then
          echo "firmware-driver: ''${#images[@]} drivers without EFI variables"
        fi
        declare -A kept_numbers=()
        if [ -n "$variable_state" ]; then
          driver_order=""
          if [ "''${#images[@]}" -gt 0 ]; then
            partition_source=$(findmnt --noheadings --first-only --nofsroot --output SOURCE \
              --target "$directory")
            partition_name=$(basename "$(readlink --canonicalize "$partition_source")")
            partition_path=$(firmware-device-path "/sys/class/block/$partition_name")
          fi
          for position in "''${!images[@]}"; do
            name=$(basename "''${images[$position]}")
            number=$(printf '%04X' $((${number_base} + position)))
            label="${label_prefix} $name"
            device_path="$partition_path$(file_node '${efi_location}'"\\$name")7FFF0400"
            option=$(load_option ${option_attributes} "$label" "$device_path" "")
            if [ "$(variable_bytes "Driver$number")" != "$option" ]; then
              if ! write_variable "Driver$number" "$option"; then
                echo "firmware-driver: $label left out, the firmware refused Driver$number"
                continue
              fi
              echo "firmware-driver: Driver$number loads $name"
            fi
            kept_numbers["$number"]=1
            driver_order+=$(little_endian $((16#$number)) 2)
          done
          label_prefix_bytes=$(text_bytes "${label_prefix} ")
          shopt -s nullglob
          for variable_file in "$variable_directory"/Driver????-"$global_guid"; do
            variable_name=$(basename "$variable_file")
            listed_number="''${variable_name:6:4}"
            listed_bytes=$(variable_bytes "Driver$listed_number")
            if [ "''${listed_bytes:12:''${#label_prefix_bytes}}" != "$label_prefix_bytes" ]; then
              continue
            fi
            if [ -z "''${kept_numbers["$listed_number"]-}" ]; then
              remove_variable "Driver$listed_number"
              echo "firmware-driver: Driver$listed_number removed"
            fi
          done
          existing_order=$(variable_bytes DriverOrder)
          for ((offset = 0; offset + 4 <= ''${#existing_order}; offset += 4)); do
            order_entry="''${existing_order:$offset:4}"
            listed_number="''${order_entry:2:2}''${order_entry:0:2}"
            listed_bytes=$(variable_bytes "Driver$listed_number")
            if [ -n "$listed_bytes" ] &&
              [ "''${listed_bytes:12:''${#label_prefix_bytes}}" != "$label_prefix_bytes" ]; then
              driver_order+="$order_entry"
            fi
          done
          if [ "$(variable_bytes DriverOrder)" != "$driver_order" ]; then
            if [ -z "$driver_order" ]; then
              remove_variable DriverOrder
              echo "firmware-driver: DriverOrder removed"
            elif write_variable DriverOrder "$driver_order"; then
              echo "firmware-driver: DriverOrder $driver_order"
            else
              echo "firmware-driver: the firmware refused DriverOrder $driver_order"
            fi
          fi
        fi
        shopt -s nullglob
        for driver_file in "$directory"/*; do
          file_name=$(basename "$driver_file")
          case "$file_name" in
          *.origin)
            if [ -z "''${kept_names["''${file_name%.origin}"]-}" ]; then
              rm "$driver_file"
            fi
            ;;
          *)
            if [ -z "''${kept_names["$file_name"]-}" ]; then
              rm "$driver_file"
              echo "firmware-driver: $file_name removed"
            fi
            ;;
          esac
        done
        if [ -z "$(ls --almost-all "$directory")" ]; then
          rmdir "$directory"
          entry_directory=$(dirname "$directory")
          if [ -z "$(ls --almost-all "$entry_directory")" ]; then
            rmdir "$entry_directory"
          fi
        fi
      '';
    };
in
{
  inherit directory_name;
  drivers =
    {
      efi_system_directory,
      images,
      predecessors,
    }:
    let
      directory = "${efi_system_directory}/EFI/cymenixos/${directory_name}";
      location = { inherit directory images; };
      placement = placement_program location;
      registration = registration_program location;
      placement_steps =
        if images == [ ] then
          [ ]
        else
          [
            (process.program_step placement_name
              "${placement}/bin/firmware-driver-placement"
              [ ]
              [ "activation" ]
            )
          ];
      placement_names = map (step: step.name) placement_steps;
    in
    {
      inherit directory placement_steps;
      registration_steps = [
        (process.program_step registration_name
          "${registration}/bin/firmware-driver-registration"
          [ ]
          ([ "activation" ] ++ placement_names ++ predecessors)
        )
      ];
    };
}
