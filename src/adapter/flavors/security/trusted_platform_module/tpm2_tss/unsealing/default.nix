{
  busybox,
  firmware_attempt,
  slot_count,
  tpm2-tools,
  tpm2-tss,
  writeScript,
}:
let
  tpm2 = "${tpm2-tools}/bin/.tpm2-wrapped";
  device_transmission = "${tpm2-tss}/lib/libtss2-tcti-device.so.0:/dev/tpmrm0";
  global_variable_guid = "8be4df61-93ca-11d0-aa0d-00e098032b8c";
  script_header = "#!${busybox}/bin/sh\n";
  current_entry_file = "${firmware_attempt.directory}/BootCurrent-${global_variable_guid}";
in
writeScript "measurement-unsealing" (
  script_header
  + ''
    export PATH=${busybox}/bin
    exec > /dev/console 2>&1
    first_index="$1"
    target="$2"
    export TPM2TOOLS_TCTI=${device_transmission}
    if [ ! -e /dev/tpmrm0 ]; then
      echo "measurement-unsealing: no TPM, nothing released"
      exit 1
    fi
    ${tpm2} startauthsession -S /run/sealing.trial
    ${tpm2} policypcr -S /run/sealing.trial -l sha256:4,9 -L /run/sealing.policy > /dev/null
    ${tpm2} flushcontext /run/sealing.trial
    rm -f /run/sealing.trial
    policy=$(od -A n -v -t x1 /run/sealing.policy | tr -d ' \n')
    rm -f /run/sealing.policy
    releases=$(${tpm2} nvreadpublic | awk -v policy="$policy" '
      /^0x/ { handle = tolower(substr($1, 1, length($1) - 1)) }
      $1 == "size:" { size = $2 }
      $1 == "authorization" && tolower($3) == policy { print handle, size }
    ')
    slot=0
    while [ ! -e "$target" ] && [ "$slot" -lt ${toString slot_count} ]; do
      index=$(( first_index + slot ))
      slot=$(( slot + 1 ))
      handle=$(printf '0x%x' "$index")
      size=$(echo "$releases" | awk -v handle="$handle" '$1 == handle { print $2 }')
      if [ -z "$size" ]; then
        continue
      fi
      ${tpm2} startauthsession --policy-session -S /run/sealing.session
      ${tpm2} policypcr -S /run/sealing.session -l sha256:4,9 > /dev/null
      if ${tpm2} nvread "$index" --size "$size" -P session:/run/sealing.session \
        -o "$target"; then
        echo "measurement-unsealing: slot $slot released"
      else
        rm -f "$target"
      fi
      ${tpm2} flushcontext /run/sealing.session
      rm -f /run/sealing.session
      if [ -e "$target" ]; then
        ${tpm2} startauthsession --policy-session -S /run/sealing.session
        ${tpm2} policypcr -S /run/sealing.session -l sha256:4,9 > /dev/null
        if ! ${tpm2} nvreadlock "$index" -P session:/run/sealing.session; then
          echo "measurement-unsealing: slot $slot readable until the next start"
        fi
        ${tpm2} flushcontext /run/sealing.session
        rm -f /run/sealing.session
      fi
    done
    if [ -e "$target" ]; then
      exit 0
    fi
    if grep -q "BOOT_IMAGE=" /proc/cmdline; then
      echo "measurement-unsealing: nothing released for this start"
      exit 1
    fi
    variable_directory=${firmware_attempt.directory}
    if [ ! -d "$variable_directory" ]; then
      echo "measurement-unsealing: nothing released for this start"
      exit 1
    fi
    if ! grep -q efivarfs /proc/filesystems; then
      /sbin/modprobe efivarfs
    fi
    if ! mountpoint -q "$variable_directory"; then
      mount -t efivarfs efivarfs "$variable_directory"
    fi
    {
      printf '\007\000\000\000'
      tail -c 2 ${current_entry_file}
    } > /run/firmware_attempt
    cat /run/firmware_attempt > ${firmware_attempt.file}
    echo "measurement-unsealing: firmware start released nothing, restart through the bootloader"
    sync
    reboot -f
  ''
)
