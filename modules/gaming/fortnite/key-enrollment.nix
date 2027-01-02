{
  coreutils,
  efibootmgr,
  startEntry,
  gnugrep,
  invocation,
  markFile,
  reasonFile,
  restart,
  writeShellApplication,
}:
writeShellApplication {
  name = "fortnite-key-enrollment";
  runtimeInputs = [coreutils efibootmgr gnugrep];
  text = ''
    setup_variable=/sys/firmware/efi/efivars/SetupMode-${(import ../../../src/adapter/system/platform/linux/firmware_variable).global_guid}
    setup_mode() {
      od --skip-bytes 4 --read-bytes 1 --format u1 --address-radix n "$setup_variable" | tr -d ' '
    }
    report() {
      mkdir --parents "$(dirname ${reasonFile})"
      printf '%s\n' "$1" > ${reasonFile}
      echo "fortnite-key-enrollment: $1" >&2
      exit 1
    }
    if [ ! -f "$setup_variable" ] || [ "$(setup_mode)" != 1 ]; then
      exit 0
    fi
    if ! enrollment_text=$(${invocation} 2>&1); then
      if ! error_text=$(grep '^error:' <<< "$enrollment_text"); then
        error_text="$enrollment_text"
      fi
      report "$error_text"
    fi
    echo "$enrollment_text" >&2
    if [ -e ${markFile} ]; then
      report "the keys are written again, and the machine restarted for them before, so it does not restart by itself"
    fi
    start_entries=$(efibootmgr)
    if ! grep --quiet '^Boot${startEntry}' <<< "$start_entries"; then
      report "the keys are written, but the firmware has no entry Boot${startEntry} for Fortnite"
    fi
    mkdir --parents "$(dirname ${markFile})"
    echo "db, KEK and PK are written, and the machine restarts for them" > ${markFile}
    sync --file-system ${markFile}
    efibootmgr --quiet --bootnext ${startEntry}
    start_entries=$(efibootmgr)
    if ! grep --quiet '^BootNext: ${startEntry}' <<< "$start_entries"; then
      report "the keys are written, but the firmware did not accept Fortnite as its next start"
    fi
    echo "fortnite-key-enrollment: the keys are written, the machine restarts once into Fortnite" >&2
    ${restart}
  '';
}
