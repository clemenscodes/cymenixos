{
  coreutils,
  gnugrep,
  prediction,
  slot_count,
  tpm2-tools,
  tpm2-tss,
  writeShellApplication,
}:
let
  slot_text = toString slot_count;
in
writeShellApplication {
  name = "measurement-sealing";
  runtimeInputs = [
    coreutils
    gnugrep
    tpm2-tools
  ];
  text = ''
    starts="$1"
    secret="$2"
    first_index="$3"
    export TPM2TOOLS_TCTI=${tpm2-tss}/lib/libtss2-tcti-device.so.0:/dev/tpmrm0
    if [ ! -e /dev/tpmrm0 ]; then
      echo "measurement-sealing: no TPM, nothing sealed"
      exit 0
    fi
    if [ ! -e "$secret" ]; then
      echo "error: measurement-sealing: $secret missing, nothing sealed" >&2
      exit 1
    fi
    work=$(mktemp --directory /run/measurement-sealing.XXXXXX)
    trap 'rm --recursive --force "$work"' EXIT
    ${prediction}/bin/measurement-prediction "$starts" > "$work/measurements"
    handles=$(tpm2_getcap handles-nv-index | tr '[:upper:]' '[:lower:]')
    slot_release() {
      local index=$(( first_index + $1 ))
      if grep --quiet --word-regexp "$(printf '0x%x' "$index")" <<< "$handles"; then
        tpm2_nvundefine --hierarchy o "$index"
      fi
    }
    slot=0
    while read -r pcr4 pcr9 kernel; do
      if [ "$slot" -ge ${slot_text} ]; then
        echo "measurement-sealing: only the first ${slot_text} entries sealed"
        break
      fi
      index=$(( first_index + slot ))
      slot_release "$slot"
      printf '%s%s' "$pcr4" "$pcr9" | tr a-f A-F | basenc --base16 --decode > "$work/values"
      tpm2_createpolicy --policy-pcr --pcr-list sha256:4,9 --pcr "$work/values" \
        --policy "$work/policy" > /dev/null
      tpm2_nvdefine "$index" --hierarchy o --size "$(stat --format %s "$secret")" \
        --attributes "ownerwrite|policyread|read_stclear" --policy "$work/policy"
      tpm2_nvwrite "$index" --hierarchy o --input "$secret"
      echo "measurement-sealing: slot $slot sealed for $kernel"
      slot=$(( slot + 1 ))
    done < "$work/measurements"
    while [ "$slot" -lt ${slot_text} ]; do
      slot_release "$slot"
      slot=$(( slot + 1 ))
    done
  '';
}
