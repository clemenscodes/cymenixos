{ packages, load_option }:
let
  inherit (packages)
    coreutils
    gawk
    glibc
    gnugrep
    gnused
    lib
    pesign
    tpm2-tools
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
  name = "boot-measurement";
  runtimeInputs = [
    coreutils
    file_system
    gawk
    glibc.bin
    gnugrep
    gnused
    pesign
    tpm2-tools
    util-linux
  ];
  text = load_option.text + ''
    menu="${mount_point}${menu_path}"
    start_mode=""
    start_kind=""
    start_image=""
    start_init=""
    start_prediction=""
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
    log=/sys/kernel/security/tpm0/binary_bios_measurements
    if ! mountpoint --quiet /sys/kernel/security; then
      mount -t securityfs securityfs /sys/kernel/security
    fi
    if [ ! -r "$log" ]; then
      log=/run/cymenixos/deployment/firmware_measurements
    fi
    if [ ! -r "$log" ]; then
      echo "boot-measurement: no event log of the firmware in securityfs or of a deployment" >&2
      exit 1
    fi
    extend() {
      printf '%s%s' "$1" "$2" | tr 'a-f' 'A-F' | basenc --base16 --decode |
        sha256sum | cut --delimiter ' ' --fields 1
    }
    authenticode() {
      pesign --hash --in="$1" --digest_type=sha256 | cut --delimiter ' ' --fields 1
    }
    zero=0000000000000000000000000000000000000000000000000000000000000000
    firmware_digests=$(tpm2_eventlog "$log" | awk '
      /PCRIndex:/ { pcr = $2 }
      /EventType:/ { type = $2 }
      pcr == 4 && type == "EV_EFI_BOOT_SERVICES_APPLICATION" { done = 1 }
      /AlgorithmId: sha256/ { sha = 1; next }
      sha && /Digest:/ {
        attempt = separated && type == "EV_EFI_ACTION"
        if (pcr == 4 && !done && !attempt) { gsub(/"/, "", $2); print $2 }
        if (pcr == 4 && type == "EV_SEPARATOR") { separated = 1 }
        sha = 0
      }
    ')
    firmware_pcr=$zero
    for digest in $firmware_digests; do
      firmware_pcr=$(extend "$firmware_pcr" "$digest")
    done
    loader_file=${if efi_loader == null then "" "" else efi_loader}
    if [ -z "$loader_file" ]; then
      echo "boot-measurement: this GRUB is no EFI application the firmware measures" >&2
      exit 1
    fi
    loader=$(authenticode "$loader_file")
    loader_pcr=$(extend "$firmware_pcr" "$loader")
    kernel=""
    declare -A firmware_flavors=(${flavor_entries})
    declare -A measured_flavors=()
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
        elif [ -n "''${measured_flavors["$list_flavor"]-}" ]; then
          older_presence=yes
        fi
        measured_flavors["$list_flavor"]=1
        list_kernel_file="${mount_point}$list_kernel"
        list_image_file="${mount_point}$list_image"
        list_image_digest=$(sha256sum "$list_image_file" | cut --delimiter ' ' --fields 1)
        if [ -n "$boot_location" ]; then
          list_location=$(efi_path "$file_system_root" "$list_image")
        else
          list_location="\\EFI\\cymenixos\\$list_flavor\\''${list_image_digest:0:16}.img"
        fi
        firmware_options=$(
          printf '%s initrd=%s' "$list_parameters" "$list_location" |
            iconv -f UTF-8 -t UTF-16LE | sha256sum | cut --delimiter ' ' --fields 1
        )
        firmware_pcr4=$(extend "$firmware_pcr" "$(authenticode "$list_kernel_file")")
        firmware_pcr9=$(extend "$(extend "$zero" "$firmware_options")" "$list_image_digest")
        if [ -n "$older_presence" ]; then
          older_firmware_lines+="$firmware_pcr4 $firmware_pcr9 $list_kernel"$'\n'
        else
          firmware_lines+="$firmware_pcr4 $firmware_pcr9 $list_kernel"$'\n'
        fi
        if [ -n "$start_mode" ]; then
          start_prediction="$firmware_pcr4 $firmware_pcr9 $list_kernel"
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
          echo "boot-measurement: $kernel loads several initramfs files" >&2
          exit 1
        fi
        kernel_file="${mount_point}''${kernel#"${file_root}"}"
        image_file="${mount_point}''${image_list[0]#"${file_root}"}"
        kernel_hash=$(authenticode "$kernel_file")
        pcr4=$(extend "$loader_pcr" "$kernel_hash")
        options=$(
          { printf 'BOOT_IMAGE=%s %s' "$kernel" "$parameters" | iconv -f UTF-8 -t UTF-16LE
            printf '\0\0'; } | sha256sum | cut --delimiter ' ' --fields 1
        )
        image=$(sha256sum "$image_file" | cut --delimiter ' ' --fields 1)
        pcr9=$(extend "$(extend "$zero" "$options")" "$image")
        kernel_name="$kernel"
        kernel=""
        if [ "$start_kind" = grub ] && [ "$kernel_name" = "$start_image" ] &&
          init_presence "$parameters"; then
          start_prediction="$pcr4 $pcr9 $kernel_name"
        fi
        if [ -n "''${seen_starts["$pcr4 $pcr9"]-}" ]; then
          continue
        fi
        seen_starts["$pcr4 $pcr9"]=1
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
        group_starts["$group_name"]+="$pcr4 $pcr9 $kernel_name"$'\n'
        ;;
      esac
    done < "$menu"
    if [ -n "$start_mode" ]; then
      printf '%s %s\n' "$start_kind" "''${start_prediction:-unpredicted}"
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
