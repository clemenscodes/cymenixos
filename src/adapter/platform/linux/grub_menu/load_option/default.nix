{ packages }:
let
  inherit (builtins) match;
  inherit (packages.lib) optional;
  inherit (packages)
    coreutils
    gawk
    gnused
    stdenvNoCC
    util-linux
    writeShellApplication
    writeText
    zfs
    ;
  global_guid = "8be4df61-93ca-11d2-aa0d-00e098032b8c";
  volume_guid = "bf9adcd7-9cf2-4f67-974b-817efee36bb6";
  text = ''
    variable_directory=/sys/firmware/efi/efivars
    global_guid=${global_guid}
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
    character_bytes() {
      local text="$1"
      local position
      local character
      for ((position = 0; position < ''${#text}; position++)); do
        character="''${text:position:1}"
        printf '%02X' "'$character"
      done
    }
    guid_bytes() {
      local guid="''${1^^}"
      guid="''${guid//-/}"
      printf '%s' "''${guid:6:2}''${guid:4:2}''${guid:2:2}''${guid:0:2}"
      printf '%s' "''${guid:10:2}''${guid:8:2}''${guid:14:2}''${guid:12:2}''${guid:16:16}"
    }
    efi_path() {
      local joined="$1$2"
      if [ "$1" = / ]; then
        joined="$2"
      fi
      printf '%s' "''${joined//\//\\}"
    }
    file_node() {
      local path_text
      path_text="$(text_bytes "$1")0000"
      printf '0404%s%s' "$(little_endian $((4 + ''${#path_text} / 2)) 2)" "$path_text"
    }
    load_option() {
      local attributes="$1"
      local label="$2"
      local device_path="$3"
      local options="$4"
      little_endian "$attributes" 4
      little_endian $((''${#device_path} / 2)) 2
      printf '%s0000%s' "$(text_bytes "$label")" "$device_path"
      text_bytes "$options"
    }
    variable_path() {
      printf '%s/%s-%s' "$variable_directory" "$1" "$global_guid"
    }
    variable_presence() {
      if [ ! -d "$variable_directory" ]; then
        return 1
      fi
      if [ -z "$(ls --almost-all "$variable_directory")" ]; then
        return 1
      fi
      return 0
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
      local content
      path=$(variable_path "$1")
      content=$(mktemp)
      if [ -e "$path" ]; then
        chattr -i "$path"
      fi
      printf '%s' "07000000$2" | basenc --base16 --decode > "$content"
      if ! dd if="$content" of="$path" conv=notrunc status=none \
        bs="$(stat --format=%s "$content")" count=1; then
        rm "$content"
        return 1
      fi
      rm "$content"
    }
    remove_variable() {
      local path
      path=$(variable_path "$1")
      chattr -i "$path"
      rm "$path"
    }
  '';
  device_path_program = writeShellApplication {
    name = "firmware-device-path";
    runtimeInputs = [
      coreutils
      gnused
    ];
    text = text + ''
      if [ "$#" -ne 1 ]; then
        echo "error: firmware-device-path: expected the directory of a block device in sysfs" >&2
        exit 1
      fi
      block_directory=$(readlink --canonicalize "$1")
      block_name=$(basename "$block_directory")
      refuse_device() {
        echo "firmware-device-path: $block_name on $1, no device path" >&2
        exit 3
      }
      partition_path() {
        local partition_directory="$1"
        local disk_directory
        local partition_guid
        local guid_pattern='^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$'
        local device_part
        local device_root
        local components
        local root_pattern='^pci[0-9a-f]{4}:[0-9a-f]{2}$'
        local bridge_pattern='^[0-9a-f]{4}:[0-9a-f]{2}:([0-9a-f]{2})\.([0-7])$'
        local current_directory
        local root_identifier
        local device_path
        local position
        local transport
        local component
        local logical_unit
        local port_number
        local namespace_identifier
        local extended_identifier
        local sector_bytes
        local partition_start
        local partition_size
        disk_directory=$(dirname "$partition_directory")
        partition_guid=$(sed --quiet 's/^PARTUUID=//p' "$partition_directory/uevent")
        if [[ ! "$partition_guid" =~ $guid_pattern ]]; then
          refuse_device "a partition without GPT"
        fi
        device_part="''${partition_directory#*/devices/}"
        if [ "$device_part" = "$partition_directory" ]; then
          refuse_device "no device"
        fi
        device_root="''${partition_directory%%/devices/*}/devices"
        IFS=/ read -r -a components <<< "$device_part"
        if [[ ! "''${components[0]}" =~ $root_pattern ]]; then
          refuse_device "''${components[0]}"
        fi
        current_directory="$device_root/''${components[0]}"
        if [ ! -f "$current_directory/firmware_node/uid" ]; then
          refuse_device "''${components[0]} without an ACPI UID"
        fi
        root_identifier=$(cat "$current_directory/firmware_node/uid")
        if [[ ! "$root_identifier" =~ ^[0-9]+$ ]]; then
          refuse_device "''${components[0]} with the ACPI UID $root_identifier"
        fi
        device_path="02010C00D041030A$(little_endian "$root_identifier" 4)"
        position=1
        while [[ "''${components[$position]-}" =~ $bridge_pattern ]]; do
          device_path+="01010600$(little_endian "''${BASH_REMATCH[2]}" 1)"
          device_path+="$(little_endian $((16#''${BASH_REMATCH[1]})) 1)"
          current_directory="$current_directory/''${components[$position]}"
          position=$((position + 1))
        done
        transport="''${components[$position]-}"
        if [[ "$transport" =~ ^ata[0-9]+$ ]]; then
          port_number=$(($(cat "$current_directory/$transport/ata_port/$transport/port_no") - 1))
          logical_unit=""
          for component in "''${components[@]:$position}"; do
            if [[ "$component" =~ ^link[0-9]+\.[0-9]+$ ]]; then
              refuse_device "a port multiplier of $transport"
            fi
            if [[ "$component" =~ ^[0-9]+:[0-9]+:[0-9]+:([0-9]+)$ ]]; then
              logical_unit=''${BASH_REMATCH[1]}
            fi
          done
          if [ -z "$logical_unit" ]; then
            refuse_device "$transport without a logical unit"
          fi
          device_path+="03120A00$(little_endian "$port_number" 2)FFFF"
          device_path+="$(little_endian "$logical_unit" 2)"
        elif [ "$transport" = nvme ]; then
          namespace_identifier=$(cat "$disk_directory/nsid")
          extended_identifier="0000000000000000"
          if [ -f "$disk_directory/eui" ]; then
            extended_identifier=$(tr --delete ' \n' < "$disk_directory/eui" | tr a-f A-F)
          fi
          device_path+="03171000$(little_endian "$namespace_identifier" 4)"
          device_path+="$extended_identifier"
        elif [[ ! "$transport" =~ ^virtio[0-9]+$ ]]; then
          refuse_device "$transport"
        fi
        sector_bytes=$(cat "$disk_directory/queue/logical_block_size")
        device_path+="04012A00$(little_endian "$(cat "$partition_directory/partition")" 4)"
        partition_start=$(($(cat "$partition_directory/start") * 512 / sector_bytes))
        partition_size=$(($(cat "$partition_directory/size") * 512 / sector_bytes))
        device_path+="$(little_endian "$partition_start" 8)$(little_endian "$partition_size" 8)"
        device_path+="$(guid_bytes "$partition_guid")0202"
        printf '%s' "$device_path"
      }
      if [ -f "$block_directory/partition" ]; then
        partition_path "$block_directory"
      elif [ -f "$block_directory/dm/uuid" ]; then
        mapper_identifier=$(cat "$block_directory/dm/uuid")
        if [[ ! "$mapper_identifier" =~ ^LVM-[A-Za-z0-9]{64}$ ]]; then
          refuse_device "a device of the device mapper that is no volume of LVM"
        fi
        shopt -s nullglob
        member_links=("$block_directory"/slaves/*)
        if [ "''${#member_links[@]}" -ne 1 ]; then
          refuse_device "a volume of LVM on ''${#member_links[@]} devices"
        fi
        member_directory=$(readlink --canonicalize "''${member_links[0]}")
        if [ ! -f "$member_directory/partition" ]; then
          refuse_device "a volume of LVM on $(basename "$member_directory")"
        fi
        volume_characters="''${mapper_identifier:36:32}"
        volume_identifier="''${volume_characters:0:6}-''${volume_characters:6:4}"
        volume_identifier+="-''${volume_characters:10:4}-''${volume_characters:14:4}"
        volume_identifier+="-''${volume_characters:18:4}-''${volume_characters:22:4}"
        volume_identifier+="-''${volume_characters:26:6}"
        identifier_bytes=$(character_bytes "$volume_identifier")
        vendor_node="0403$(little_endian $((20 + ''${#identifier_bytes} / 2)) 2)"
        vendor_node+="$(guid_bytes ${volume_guid})$identifier_bytes"
        member_path=$(partition_path "$member_directory")
        printf '%s%s' "$member_path" "$vendor_node"
      else
        refuse_device "a device that is neither a partition nor a volume of LVM"
      fi
      printf '\n'
    '';
  };
  text_file = writeText "load-option.sh" text;
  partition_guid = "12345678-9abc-def0-1234-56789abcdef0";
  partition_bytes = "78563412BC9AF0DE123456789ABCDEF00202";
  root_node = "02010C00D041030A00000000";
  serial_expectation =
    root_node
    + "010106000017"
    + "03120A000000FFFF0000"
    + "04012A00"
    + "01000000"
    + "0008000000000000"
    + "0060090000000000"
    + partition_bytes;
  memory_path =
    root_node
    + "010106000201"
    + "010106000000"
    + "03171000"
    + "01000000"
    + "0025385A9140EE88"
    + "04012A00"
    + "02000000"
    + "0008000000000000"
    + "0000100000000000"
    + partition_bytes;
  volume_expectation =
    memory_path
    + "04033A00"
    + "D7DC9ABFF29C674F974B817EFEE36BB6"
    + "616263444546"
    + "2D30313233"
    + "2D34353637"
    + "2D38396162"
    + "2D63646566"
    + "2D4748494A"
    + "2D4B4C4D4E4F50";
  option_expectation =
    "01000000"
    + "0A00"
    + "42000000"
    + "040406000000"
    + "7FFF0400"
    + "6F0074003D003100";
  checked_program = stdenvNoCC.mkDerivation {
    name = "firmware-device-path";
    dontUnpack = true;
    nativeBuildInputs = [ coreutils ];
    buildPhase = ''
      write_partition() {
        local directory="$1"
        mkdir --parents "$directory"
        printf '%s\n' "$2" > "$directory/partition"
        printf '%s\n' "$3" > "$directory/start"
        printf '%s\n' "$4" > "$directory/size"
        printf 'DEVTYPE=partition\nPARTUUID=${partition_guid}\n' > "$directory/uevent"
      }
      expect_path() {
        local found
        found=$(${device_path_program}/bin/firmware-device-path "$1")
        if [ "$found" != "$2" ]; then
          echo "error: firmware-device-path: $1: $found, expected $2" >&2
          exit 1
        fi
      }
      expect_refusal() {
        local status=0
        ${device_path_program}/bin/firmware-device-path "$1" || status=$?
        if [ "$status" -ne 3 ]; then
          echo "error: firmware-device-path: $1 ended with $status, expected 3" >&2
          exit 1
        fi
      }
      sysfs="$PWD/sys/devices"
      mkdir --parents "$sysfs/pci0000:00/firmware_node"
      printf '0\n' > "$sysfs/pci0000:00/firmware_node/uid"
      serial_controller="$sysfs/pci0000:00/0000:00:17.0"
      mkdir --parents "$serial_controller/ata1/ata_port/ata1"
      printf '1\n' > "$serial_controller/ata1/ata_port/ata1/port_no"
      serial_disk="$serial_controller/ata1/host0/target0:0:0/0:0:0:0/block/sda"
      mkdir --parents "$serial_disk/queue"
      printf '512\n' > "$serial_disk/queue/logical_block_size"
      write_partition "$serial_disk/sda1" 1 2048 614400
      expect_path "$serial_disk/sda1" "${serial_expectation}"
      memory_disk="$sysfs/pci0000:00/0000:00:01.2/0000:02:00.0/nvme/nvme0/nvme0n1"
      mkdir --parents "$memory_disk/queue"
      printf '512\n' > "$memory_disk/queue/logical_block_size"
      printf '1\n' > "$memory_disk/nsid"
      printf '00 25 38 5a 91 40 ee 88\n' > "$memory_disk/eui"
      write_partition "$memory_disk/nvme0n1p2" 2 2048 1048576
      expect_path "$memory_disk/nvme0n1p2" "${memory_path}"
      volume_device="$sysfs/virtual/block/dm-0"
      mkdir --parents "$volume_device/dm" "$volume_device/slaves"
      group_characters=ABCDEFGHIJKLMNOPQRSTUVWXYZ012345
      volume_characters=abcDEF0123456789abcdefGHIJKLMNOP
      printf 'LVM-%s%s\n' "$group_characters" "$volume_characters" > "$volume_device/dm/uuid"
      ln --symbolic "$memory_disk/nvme0n1p2" "$volume_device/slaves/nvme0n1p2"
      expect_path "$volume_device" "${volume_expectation}"
      opened_device="$sysfs/virtual/block/dm-1"
      mkdir --parents "$opened_device/dm" "$opened_device/slaves"
      printf 'CRYPT-LUKS2-0123456789abcdef0123456789abcdef-vault\n' > "$opened_device/dm/uuid"
      ln --symbolic "$memory_disk/nvme0n1p2" "$opened_device/slaves/nvme0n1p2"
      expect_refusal "$opened_device"
      encrypted_volume="$sysfs/virtual/block/dm-2"
      mkdir --parents "$encrypted_volume/dm" "$encrypted_volume/slaves"
      printf 'LVM-%s%s\n' "$group_characters" "$volume_characters" > "$encrypted_volume/dm/uuid"
      ln --symbolic "$opened_device" "$encrypted_volume/slaves/dm-1"
      expect_refusal "$encrypted_volume"
      universal_controller="$sysfs/pci0000:00/0000:00:14.0"
      universal_disk="$universal_controller/usb2/2-1/2-1:1.0/host6/target6:0:0/6:0:0:0/block/sdb"
      mkdir --parents "$universal_disk/queue"
      write_partition "$universal_disk/sdb1" 1 2048 614400
      expect_refusal "$universal_disk/sdb1"
      source ${text_file}
      option=$(load_option 1 B "$(file_node "")7FFF0400" "ot=1")
      if [ "$option" != "${option_expectation}" ]; then
        echo "error: load-option: $option, expected ${option_expectation}" >&2
        exit 1
      fi
    '';
    installPhase = ''
      mkdir --parents "$out/bin"
      ln --symbolic ${device_path_program}/bin/firmware-device-path \
        "$out/bin/firmware-device-path"
    '';
  };
  file_system_program =
    { reading, root }:
    let
      dataset_presence = match ".*@" root != null;
    in
    writeShellApplication {
      name = "firmware-file-system";
      runtimeInputs = [
        checked_program
        coreutils
        gawk
        util-linux
      ]
      ++ optional dataset_presence zfs;
      text =
        if reading then
          ''
            mount_point="$1"
            source=$(findmnt --noheadings --first-only --nofsroot --output SOURCE \
              --target "$mount_point")
            format=$(findmnt --noheadings --first-only --output FSTYPE --target "$mount_point")
            if [ "$format" = zfs ]; then
              pool_name="''${source%%/*}"
              source=$(zpool list -v -H -P "$pool_name" | awk '$1 ~ /^\// { print $1; exit }')
            fi
            if [ ! -b "$source" ]; then
              echo "firmware-file-system: $mount_point on $source, no block device" >&2
              exit 3
            fi
            block_name=$(basename "$(readlink --canonicalize "$source")")
            firmware-device-path "/sys/class/block/$block_name"
          ''
        else
          ''
            echo "firmware-file-system: $1 on a file system the firmware does not read" >&2
            exit 3
          '';
    };
in
{
  inherit text;
  memory_location = "EFI/cymenixos/memory";
  device_path = checked_program;
  file_system = file_system_program;
}
