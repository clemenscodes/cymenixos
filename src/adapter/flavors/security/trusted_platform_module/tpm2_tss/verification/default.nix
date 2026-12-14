{
  coreutils,
  gawk,
  prediction,
  tpm2-tools,
  tpm2-tss,
  writeShellApplication,
}:
let
  prediction_path = "${prediction}/bin/measurement-prediction";
in
writeShellApplication {
  name = "measurement-verification";
  runtimeInputs = [
    coreutils
    gawk
    tpm2-tools
    tpm2-tss
  ];
  text = ''
    export TPM2TOOLS_TCTI=device:/dev/tpmrm0
    starts="$1"
    mode="$2"
    if [ ! -e /dev/tpmrm0 ]; then
      exit 0
    fi
    record_directory=$("$starts" directory)
    record_prefix="${prediction_path} $starts"
    start_verification() {
      if ! prediction=$(${prediction_path} "$starts" start); then
        echo "measurement-verification: no prediction of this start"
        return 0
      fi
      read -r kind predicted_pcr4 predicted_pcr9 _ <<< "$prediction"
      if [ "$predicted_pcr4" = unpredicted ]; then
        echo "measurement-verification: no prediction for this $kind start"
        return 0
      fi
      if ! registers=$(tpm2_pcrread sha256:4,9); then
        echo "measurement-verification: no registers of the TPM to compare"
        return 0
      fi
      actual_pcr4=$(awk '$1 == "4" { print tolower(substr($3, 3)) }' <<< "$registers")
      actual_pcr9=$(awk '$1 == "9" { print tolower(substr($3, 3)) }' <<< "$registers")
      if [ "$predicted_pcr4" = "$actual_pcr4" ] && [ "$predicted_pcr9" = "$actual_pcr9" ]; then
        result=match
        echo "measurement-verification: $kind start matches its prediction"
      else
        result=mismatch
        echo "error: measurement-verification: $kind start differs from its prediction," \
          "PCR 4 $predicted_pcr4 predicted, $actual_pcr4 found," \
          "PCR 9 $predicted_pcr9 predicted, $actual_pcr9 found"
      fi
      if [ ! -d "$record_directory" ]; then
        return 0
      fi
      record="$record_directory/verification-$kind"
      record_line="$record_prefix $result"
      recorded_line=""
      if [ -f "$record" ]; then
        recorded_line=$(cat "$record")
      fi
      if [ "$recorded_line" != "$record_line" ]; then
        printf '%s\n' "$record_line" > "$record"
      fi
    }
    if [ "$mode" = start ]; then
      start_verification
      exit 0
    fi
    default_kind=$("$starts" default)
    if [ -z "$default_kind" ]; then
      exit 0
    fi
    start_verification
    record="$record_directory/verification-$default_kind"
    recorded_line=""
    if [ -f "$record" ]; then
      recorded_line=$(cat "$record")
    fi
    case "$recorded_line" in
    "$record_prefix match")
      echo "measurement-verification: prediction of a $default_kind start verified"
      ;;
    "$record_prefix mismatch")
      echo "error: measurement-verification: prediction of a $default_kind start failed" \
        "on this machine, so its next default start releases nothing sealed" >&2
      exit 1
      ;;
    *)
      echo "measurement-verification: prediction of a $default_kind start unverified"
      ;;
    esac
  '';
}
