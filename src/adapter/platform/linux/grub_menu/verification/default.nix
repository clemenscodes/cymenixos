{ packages }:
let
  inherit (packages)
    coreutils
    gawk
    tpm2-tools
    tpm2-tss
    writeShellApplication
    ;
  device_transmission = "device:/dev/tpmrm0";
in
{
  measurement_path,
  record_directory,
  menu_file,
}:
let
  start_program = writeShellApplication {
    name = "boot-verification";
    runtimeInputs = [
      coreutils
      gawk
      tpm2-tools
      tpm2-tss
    ];
    text = ''
      export TPM2TOOLS_TCTI=${device_transmission}
      if [ ! -e /dev/tpmrm0 ]; then
        exit 0
      fi
      if ! prediction=$(${measurement_path} start); then
        echo "boot-verification: no prediction of this start could be made"
        exit 0
      fi
      read -r kind predicted_pcr4 predicted_pcr9 _ <<< "$prediction"
      if [ "$predicted_pcr4" = unpredicted ]; then
        echo "boot-verification: no prediction for this $kind start"
        exit 0
      fi
      if ! registers=$(tpm2_pcrread sha256:4,9); then
        echo "boot-verification: the TPM gave no registers to compare"
        exit 0
      fi
      actual_pcr4=$(awk '$1 == "4" { print tolower(substr($3, 3)) }' <<< "$registers")
      actual_pcr9=$(awk '$1 == "9" { print tolower(substr($3, 3)) }' <<< "$registers")
      if [ "$predicted_pcr4" = "$actual_pcr4" ] && [ "$predicted_pcr9" = "$actual_pcr9" ]; then
        result=match
        echo "boot-verification: this $kind start matches its prediction"
      else
        result=mismatch
        echo "error: boot-verification: this $kind start differs from its prediction," \
          "PCR 4 $predicted_pcr4 predicted, $actual_pcr4 found," \
          "PCR 9 $predicted_pcr9 predicted, $actual_pcr9 found"
      fi
      if [ ! -d "${record_directory}" ]; then
        exit 0
      fi
      record="${record_directory}/verification-$kind"
      record_line="${measurement_path} $result"
      recorded_line=""
      if [ -f "$record" ]; then
        recorded_line=$(cat "$record")
      fi
      if [ "$recorded_line" != "$record_line" ]; then
        printf '%s\n' "$record_line" > "$record"
      fi
    '';
  };
  check_program = writeShellApplication {
    name = "boot-verification-check";
    runtimeInputs = [
      coreutils
      gawk
    ];
    text = ''
      if [ ! -e /dev/tpmrm0 ]; then
        exit 0
      fi
      default_kind=$(awk '
        /^menuentry .*--id default / { inside = 1; kind = "grub"; next }
        inside && /^ *bootnext / { kind = "firmware" }
        inside && /^ *}/ { print kind; exit }
      ' "${menu_file}")
      if [ -z "$default_kind" ]; then
        exit 0
      fi
      ${start_program}/bin/boot-verification
      record="${record_directory}/verification-$default_kind"
      recorded_line=""
      if [ -f "$record" ]; then
        recorded_line=$(cat "$record")
      fi
      case "$recorded_line" in
      "${measurement_path} match")
        echo "boot-verification-check: the prediction of a $default_kind start is verified"
        ;;
      "${measurement_path} mismatch")
        echo "error: boot-verification-check: the prediction of a $default_kind start failed" \
          "on this machine, so its next default start releases no host key" >&2
        exit 1
        ;;
      *)
        echo "boot-verification-check: the prediction of a $default_kind start is unverified" \
          "on this machine"
        ;;
      esac
    '';
  };
in
{
  start_program = "${start_program}/bin/boot-verification";
  check_program = "${check_program}/bin/boot-verification-check";
}
