{ packages, encoding_text }:
let
  inherit (packages)
    coreutils
    gnused
    stdenvNoCC
    writeShellApplication
    ;
  program = writeShellApplication {
    name = "firmware-device-path";
    runtimeInputs = [
      coreutils
      gnused
    ];
    text = encoding_text + ''
      if [ "$#" -ne 1 ]; then
        echo "error: firmware-device-path: expected the directory of a partition in sysfs" >&2
        exit 1
      fi
      partition_directory=$(readlink --canonicalize "$1")
      disk_directory=$(dirname "$partition_directory")
      partition_name=$(basename "$partition_directory")
      partition_guid=$(sed --quiet 's/^PARTUUID=//p' "$partition_directory/uevent")
      guid_pattern='^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$'
      if [[ ! "$partition_guid" =~ $guid_pattern ]]; then
        echo "error: firmware-device-path: $partition_name is no partition of GPT" >&2
        exit 1
      fi
      refuse_transport() {
        echo "error: firmware-device-path: $partition_name on $1, no device path" >&2
        exit 1
      }
      device_part="''${partition_directory#*/devices/}"
      if [ "$device_part" = "$partition_directory" ]; then
        refuse_transport "no device"
      fi
      device_root="''${partition_directory%%/devices/*}/devices"
      IFS=/ read -r -a components <<< "$device_part"
      root_pattern='^pci[0-9a-f]{4}:[0-9a-f]{2}$'
      bridge_pattern='^[0-9a-f]{4}:[0-9a-f]{2}:([0-9a-f]{2})\.([0-7])$'
      if [[ ! "''${components[0]}" =~ $root_pattern ]]; then
        refuse_transport "''${components[0]}"
      fi
      current_directory="$device_root/''${components[0]}"
      if [ ! -f "$current_directory/firmware_node/uid" ]; then
        refuse_transport "''${components[0]} without an ACPI UID"
      fi
      root_identifier=$(cat "$current_directory/firmware_node/uid")
      if [[ ! "$root_identifier" =~ ^[0-9]+$ ]]; then
        refuse_transport "''${components[0]} with the ACPI UID $root_identifier"
      fi
      device_path="02010C00D041030A$(little_endian "$root_identifier" 4)"
      position=1
      while [[ "''${components[$position]-}" =~ $bridge_pattern ]]; do
        device_number=$((16#''${BASH_REMATCH[1]}))
        function_number=''${BASH_REMATCH[2]}
        device_path+="01010600$(little_endian "$function_number" 1)"
        device_path+="$(little_endian "$device_number" 1)"
        current_directory="$current_directory/''${components[$position]}"
        position=$((position + 1))
      done
      transport="''${components[$position]-}"
      if [[ "$transport" =~ ^ata[0-9]+$ ]]; then
        port_file="$current_directory/$transport/ata_port/$transport/port_no"
        port_number=$(($(cat "$port_file") - 1))
        logical_unit=""
        for component in "''${components[@]:$position}"; do
          if [[ "$component" =~ ^link[0-9]+\.[0-9]+$ ]]; then
            refuse_transport "a port multiplier of $transport"
          fi
          if [[ "$component" =~ ^[0-9]+:[0-9]+:[0-9]+:([0-9]+)$ ]]; then
            logical_unit=''${BASH_REMATCH[1]}
          fi
        done
        if [ -z "$logical_unit" ]; then
          refuse_transport "$transport without a logical unit"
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
        refuse_transport "$transport"
      fi
      sector_bytes=$(cat "$disk_directory/queue/logical_block_size")
      partition_number=$(cat "$partition_directory/partition")
      partition_start=$(($(cat "$partition_directory/start") * 512 / sector_bytes))
      partition_size=$(($(cat "$partition_directory/size") * 512 / sector_bytes))
      device_path+="04012A00$(little_endian "$partition_number" 4)"
      device_path+="$(little_endian "$partition_start" 8)$(little_endian "$partition_size" 8)"
      device_path+="$(guid_bytes "$partition_guid")0202"
      printf '%s\n' "$device_path"
    '';
  };
  partition_guid = "12345678-9abc-def0-1234-56789abcdef0";
  root_node = "02010C00D041030A00000000";
  partition_node =
    partition_number: start: size:
    "04012A00${partition_number}${start}${size}"
    + "78563412BC9AF0DE123456789ABCDEF00202";
  serial_expectation =
    root_node
    + "010106000017"
    + "03120A000000FFFF0000"
    + partition_node "01000000" "0008000000000000" "0060090000000000";
  memory_expectation =
    root_node
    + "010106000201"
    + "010106000000"
    + "03171000010000000025385A9140EE88"
    + partition_node "02000000" "0008000000000000" "0000100000000000";
in
stdenvNoCC.mkDerivation {
  name = "firmware-device-path";
  dontUnpack = true;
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
      found=$(${program}/bin/firmware-device-path "$1")
      if [ "$found" != "$2" ]; then
        echo "error: firmware-device-path: $1: $found, expected $2" >&2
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
    expect_path "$memory_disk/nvme0n1p2" "${memory_expectation}"
    universal_controller="$sysfs/pci0000:00/0000:00:14.0"
    universal_disk="$universal_controller/usb2/2-1/2-1:1.0/host6/target6:0:0/6:0:0:0/block/sdb"
    mkdir --parents "$universal_disk/queue"
    write_partition "$universal_disk/sdb1" 1 2048 614400
    if ${program}/bin/firmware-device-path "$universal_disk/sdb1"; then
      echo "error: firmware-device-path: a disk of USB has a device path" >&2
      exit 1
    fi
  '';
  installPhase = ''
    mkdir --parents "$out/bin"
    ln --symbolic ${program}/bin/firmware-device-path "$out/bin/firmware-device-path"
  '';
}
