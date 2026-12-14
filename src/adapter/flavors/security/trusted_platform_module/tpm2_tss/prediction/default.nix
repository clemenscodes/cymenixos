{
  coreutils,
  gawk,
  glibc,
  pesign,
  tpm2-tools,
  util-linux,
  writeShellApplication,
}:
writeShellApplication {
  name = "measurement-prediction";
  runtimeInputs = [
    coreutils
    gawk
    glibc.bin
    pesign
    tpm2-tools
    util-linux
  ];
  text = ''
    starts="$1"
    log=/sys/kernel/security/tpm0/binary_bios_measurements
    if ! mountpoint --quiet /sys/kernel/security; then
      mount -t securityfs securityfs /sys/kernel/security
    fi
    if [ ! -r "$log" ]; then
      log=/run/cymenixos/deployment/firmware_measurements
    fi
    if [ ! -r "$log" ]; then
      echo "error: measurement-prediction: no event log of the firmware" >&2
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
    prediction() {
      IFS=$'\t' read -r _ kernel programs termination image command_line <<< "$1"
      pcr4="$firmware_pcr"
      read -r -a program_list <<< "$programs"
      for program in "''${program_list[@]}"; do
        pcr4=$(extend "$pcr4" "$(authenticode "$program")")
      done
      options=$(
        { printf '%s' "$command_line" | iconv -f UTF-8 -t UTF-16LE
          if [ "$termination" = zero ]; then
            printf '\0\0'
          fi; } | sha256sum | cut --delimiter ' ' --fields 1
      )
      image_digest=$(sha256sum "$image" | cut --delimiter ' ' --fields 1)
      pcr9=$(extend "$(extend "$zero" "$options")" "$image_digest")
      printf '%s %s %s\n' "$pcr4" "$pcr9" "$kernel"
    }
    if [ "''${2-}" = start ]; then
      start_line=$("$starts" start)
      start_kind="''${start_line%%$'\t'*}"
      if [ "$start_line" = "$start_kind" ]; then
        printf '%s unpredicted\n' "$start_kind"
      else
        printf '%s %s' "$start_kind" "$(prediction "$start_line")"
        printf '\n'
      fi
      exit 0
    fi
    start_lines=$("$starts")
    while IFS= read -r start_line; do
      if [ -n "$start_line" ]; then
        prediction "$start_line"
      fi
    done <<< "$start_lines"
  '';
}
