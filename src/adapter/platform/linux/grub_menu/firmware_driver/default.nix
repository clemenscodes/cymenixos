{ packages, process }:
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
  global_guid = "8be4df61-93ca-11d2-aa0d-00e098032b8c";
  directory_name = "drivers";
  efi_location = "\\EFI\\cymenixos\\${directory_name}";
  encoding_text = ''
    little_endian() {
      local value="$1"
      local width="$2"
      local position
      for ((position = 0; position < width; position++)); do
        printf '%02X' $(((value >> (8 * position)) & 255))
      done
    }
    text_bytes() {
      local text="$1"
      local position
      local character
      for ((position = 0; position < ''${#text}; position++)); do
        character="''${text:position:1}"
        printf '%02X00' "'$character"
      done
    }
    guid_bytes() {
      local guid="''${1^^}"
      guid="''${guid//-/}"
      printf '%s' "''${guid:6:2}''${guid:4:2}''${guid:2:2}''${guid:0:2}"
      printf '%s' "''${guid:10:2}''${guid:8:2}''${guid:14:2}''${guid:12:2}''${guid:16:16}"
    }
  '';
  device_path = import ./device_path { inherit packages encoding_text; };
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
        device_path
        e2fsprogs
        util-linux
      ];
      text = encoding_text + ''
        directory="${directory}"
        images=(${escapeShellArgs images})
        if [ ! -d "$directory" ]; then
          exit 0
        fi
        declare -A kept_names=()
        for image in "''${images[@]}"; do
          kept_names["$(basename "$image")"]=1
        done
        variable_directory=/sys/firmware/efi/efivars
        global_guid=${global_guid}
        work=$(mktemp --directory)
        trap 'rm --recursive --force "$work"' EXIT
        variable_path() {
          printf '%s/%s-%s' "$variable_directory" "$1" "$global_guid"
        }
        variable_bytes() {
          local path
          path=$(variable_path "$1")
          if [ ! -f "$path" ]; then
            return 0
          fi
          od --address-radix=n --format=x1 --output-duplicates "$path" |
            tr --delete ' \n' | tr a-f A-F | cut --characters=9-
        }
        write_variable() {
          local path
          path=$(variable_path "$1")
          if [ -e "$path" ]; then
            chattr -i "$path"
          fi
          printf '%s' "07000000$2" | basenc --base16 --decode > "$work/variable"
          dd if="$work/variable" of="$path" conv=notrunc status=none \
            bs="$(stat --format=%s "$work/variable")" count=1
        }
        remove_variable() {
          local path
          path=$(variable_path "$1")
          chattr -i "$path"
          rm "$path"
        }
        if [ ! -d "$variable_directory" ] ||
          [ -z "$(ls --almost-all "$variable_directory")" ]; then
          if [ "''${#images[@]}" -gt 0 ]; then
            echo "firmware-driver: ''${#images[@]} drivers without EFI variables"
          fi
          variable_presence=""
        else
          variable_presence=yes
        fi
        declare -A kept_numbers=()
        if [ -n "$variable_presence" ]; then
          driver_order=""
          if [ "''${#images[@]}" -gt 0 ]; then
            partition_source=$(findmnt --noheadings --output SOURCE --target "$directory")
            partition_name=$(basename "$partition_source")
            disk_node=$(firmware-device-path "/sys/class/block/$partition_name")
          fi
          for position in "''${!images[@]}"; do
            name=$(basename "''${images[$position]}")
            number=$(printf '%04X' $((${number_base} + position)))
            label="${label_prefix} $name"
            file_text="$(text_bytes '${efi_location}'"\\$name")0000"
            file_node="0404$(little_endian $((4 + ''${#file_text} / 2)) 2)$file_text"
            device_path="$disk_node''${file_node}7FFF0400"
            option="$(little_endian ${option_attributes} 4)"
            option+="$(little_endian $((''${#device_path} / 2)) 2)"
            option+="$(text_bytes "$label")0000$device_path"
            kept_numbers["$number"]=1
            driver_order+=$(little_endian $((16#$number)) 2)
            if [ "$(variable_bytes "Driver$number")" = "$option" ]; then
              continue
            fi
            write_variable "Driver$number" "$option"
            echo "firmware-driver: Driver$number loads $name"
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
          if [ "$(variable_bytes DriverOrder)" != "$driver_order" ]; then
            if [ -z "$driver_order" ]; then
              remove_variable DriverOrder
              echo "firmware-driver: DriverOrder removed"
            else
              write_variable DriverOrder "$driver_order"
              echo "firmware-driver: DriverOrder $driver_order"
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
