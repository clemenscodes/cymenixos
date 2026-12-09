{ packages }:
let
  inherit (packages)
    coreutils
    gawk
    glibc
    gnugrep
    gnused
    pesign
    tpm2-tools
    util-linux
    writeShellApplication
    ;
in
{
  mount_point,
  menu_path,
  efi_loader,
}:
writeShellApplication {
  name = "boot-measurement";
  runtimeInputs = [
    coreutils
    gawk
    glibc.bin
    gnugrep
    gnused
    pesign
    tpm2-tools
    util-linux
  ];
  text = ''
    menu="${mount_point}${menu_path}"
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
      sha && /Digest:/ { if (pcr == 4 && !done) { gsub(/"/, "", $2); print $2 }; sha = 0 }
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
    grep --extended-regexp '^[[:space:]]*(linux|if ! initrd) ' "$menu" |
      sed 's/^[[:space:]]*//' | while IFS= read -r line; do
      case "$line" in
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
        kernel_file="${mount_point}$kernel"
        image_file="${mount_point}''${image_list[0]}"
        pcr4=$(extend "$loader_pcr" "$(authenticode "$kernel_file")")
        options=$(
          { printf 'BOOT_IMAGE=%s %s' "$kernel" "$parameters" | iconv -f UTF-8 -t UTF-16LE
            printf '\0\0'; } | sha256sum | cut --delimiter ' ' --fields 1
        )
        image=$(sha256sum "$image_file" | cut --delimiter ' ' --fields 1)
        pcr9=$(extend "$(extend "$zero" "$options")" "$image")
        printf '%s %s %s\n' "$pcr4" "$pcr9" "$kernel"
        kernel=""
        ;;
      esac
    done
  '';
}
