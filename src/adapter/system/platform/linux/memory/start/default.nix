{ packages }:
let
  inherit (packages)
    coreutils
    e2fsprogs
    gawk
    kmod
    util-linux
    writeShellApplication
    ;
  load_option = import ../../load_option { inherit packages; };
  inherit (load_option) memory_location;
  boot_index = "BF00";
  label = "CymenixOS memory";
in
{
  signature,
  system_directory,
  boot_directory,
  kernel_restart_probe,
}:
writeShellApplication {
  name = "memory-start";
  runtimeInputs = [
    coreutils
    e2fsprogs
    gawk
    kmod
    load_option.device_path
    util-linux
  ];
  text = load_option.text + ''
    deployment="$1"
    start_time=$(date +%s)
    log_event() {
      echo "memory-start: $1 ($(($(date +%s) - start_time))s)"
    }
    initrd="$deployment/initrd"
    if [ -f "$deployment/seed" ]; then
      size=$(stat --format=%s "$initrd")
      {
        cat "$initrd"
        head --bytes=$(((4 - size % 4) % 4)) /dev/zero
        cat "$deployment/seed"
      } > "$deployment/initrd-seeded"
      initrd="$deployment/initrd-seeded"
    fi
    parameters=$(head --lines=1 "$deployment/parameters")
    if [ -d /sys/firmware/efi ] && ! mountpoint --quiet "$variable_directory"; then
      if ! awk '$NF == "efivarfs" { known = 1 } END { exit !known }' /proc/filesystems; then
        if ! modprobe efivarfs; then
          echo "error: memory-start: efivarfs neither built in nor loadable" >&2
          exit 1
        fi
      fi
      if ! mount --types efivarfs efivarfs "$variable_directory"; then
        echo "error: memory-start: efivarfs not mounted at $variable_directory" >&2
        exit 1
      fi
      log_event "EFI variables mounted"
    fi
    restart() {
      sync
      nohup sh -c 'sleep 2; reboot' < /dev/null > /dev/console 2>&1 &
      log_event "$1"
    }
    driver_presence() {
      local system_directory="$1"
      local driver_name="$2"
      [ -f "$system_directory/EFI/cymenixos/drivers/$driver_name" ]
    }
    system_directory="${if system_directory == null then "" else system_directory}"
    boot_directory="${boot_directory}"
    if [ -n "$system_directory" ] && ! mountpoint --quiet "$system_directory"; then
      log_event "no EFI system partition at $system_directory"
      system_directory=""
    fi
    kernel_bytes=$(stat --format=%s "$deployment/kernel")
    initrd_bytes=$(stat --format=%s "$initrd")
    needed_bytes=$((kernel_bytes + initrd_bytes + 4194304))
    target_directory=""
    if variable_presence && [ -n "$system_directory" ]; then
      system_bytes=$(df --output=avail --block-size=1 "$system_directory" | tail -1)
      if [ "$system_bytes" -gt "$needed_bytes" ]; then
        target_directory="$system_directory"
      elif findmnt --noheadings --mountpoint "$boot_directory" > /dev/null; then
        boot_format=$(findmnt --noheadings --first-only --output FSTYPE \
          --mountpoint "$boot_directory")
        boot_source=$(findmnt --noheadings --first-only --nofsroot --output SOURCE \
          --mountpoint "$boot_directory")
        boot_driver=""
        case "$boot_format" in
        ext2 | ext3 | ext4) boot_driver=ext2_x64.efi ;;
        btrfs) boot_driver=btrfs_x64.efi ;;
        vfat) boot_driver="" ;;
        *) boot_driver=absent ;;
        esac
        boot_bytes=$(df --output=avail --block-size=1 "$boot_directory" | tail -1)
        boot_reading=yes
        if [ "$boot_driver" = absent ] || [ ! -b "$boot_source" ]; then
          boot_reading=""
        elif [ -n "$boot_driver" ] && ! driver_presence "$system_directory" "$boot_driver"; then
          boot_reading=""
        fi
        boot_name=$(basename "$(readlink --canonicalize "$boot_source")")
        if [ -f "/sys/class/block/$boot_name/dm/uuid" ] &&
          ! driver_presence "$system_directory" volume_driver_x64.efi; then
          boot_reading=""
        fi
        if [ -n "$boot_reading" ] && [ "$boot_bytes" -gt "$needed_bytes" ]; then
          target_directory="$boot_directory"
        fi
      fi
    fi
    device_path=""
    if [ -n "$target_directory" ]; then
      target_source=$(findmnt --noheadings --first-only --nofsroot --output SOURCE \
        --mountpoint "$target_directory")
      target_name=$(basename "$(readlink --canonicalize "$target_source")")
      if ! device_path=$(firmware-device-path "/sys/class/block/$target_name"); then
        path_status=$?
        if [ "$path_status" -ne 3 ]; then
          exit "$path_status"
        fi
        log_event "no device path of the firmware for $target_name, so kexec starts it"
        target_directory=""
      fi
    fi
    if [ -z "$target_directory" ]; then
      "$deployment/kexec" --load "$deployment/kernel" --initrd="$initrd" \
        --command-line="$parameters"
      kernel_restart_probe="${
        if kernel_restart_probe == null then "" else kernel_restart_probe
      }"
      if [ -n "$kernel_restart_probe" ] && "$kernel_restart_probe"; then
        log_event "kernel of the system in memory loaded, the init restarts into it"
        restart "restart through the init"
        exit 0
      fi
      log_event "kernel of the system in memory loaded; this init cannot start it, the start does"
      sync
      nohup sh -c "sleep 2; sync; \"$deployment/kexec\" --exec" < /dev/null > /dev/console 2>&1 &
      exit 0
    fi
    memory_directory="$target_directory/${memory_location}"
    rm --recursive --force "$memory_directory"
    mkdir --parents "$memory_directory"
    cp "$deployment/kernel" "$memory_directory/kernel.efi"
    cp "$initrd" "$memory_directory/initrd.img"
    sync
    log_event "system in memory written in $memory_directory"
    secure_boot=$(variable_bytes SecureBoot)
    if [ "''${secure_boot: -2}" = 01 ]; then
      ${
        if signature == null then
          ''
            echo "error: memory-start: Secure Boot is on and no signer signs the kernel" >&2
            exit 1
          ''
        else
          ''
            ${signature} "$memory_directory/kernel.efi"
            log_event "kernel of the system in memory signed"
          ''
      }fi
    target_root=$(findmnt --noheadings --first-only --output FSROOT \
      --mountpoint "$target_directory")
    kernel_path=$(efi_path "$target_root" "/${memory_location}/kernel.efi")
    initrd_path=$(efi_path "$target_root" "/${memory_location}/initrd.img")
    option=$(load_option 1 "${label}" "$device_path$(file_node "$kernel_path")7FFF0400" \
      "$parameters initrd=$initrd_path")
    if ! write_variable Boot${boot_index} "$option"; then
      echo "error: memory-start: the firmware refused Boot${boot_index}" >&2
      exit 1
    fi
    if ! write_variable BootNext "$(little_endian $((16#${boot_index})) 2)"; then
      echo "error: memory-start: the firmware refused BootNext" >&2
      exit 1
    fi
    log_event "Boot${boot_index} starts the system in memory once"
    restart "restart through the init into the firmware"
  '';
}
