{ cymenixos }:
let
  inherit (cymenixos.packages) util-linux writeShellApplication;
  status = cymenixos.storage.installation_status;
in
writeShellApplication {
  name = "signature-probe";
  runtimeInputs = [ util-linux ];
  text = ''
    device="$1"
    format="$2"
    identity="''${3-}"
    if export_text=$(blkid --probe --output export "$device"); then
      file_system_format=""
      table_format=""
      found_identity=""
      while IFS='=' read -r tag value; do
        if [ "$tag" = TYPE ]; then
          file_system_format="$value"
        fi
        if [ "$tag" = PTTYPE ]; then
          table_format="$value"
        fi
        if [ "$tag" = UUID ]; then
          found_identity="$value"
        fi
      done <<< "$export_text"
      signature_format="$file_system_format"
      if [ -z "$signature_format" ]; then
        signature_format="$table_format"
      fi
      if [ "$signature_format" = "$format" ]; then
        if [ -n "$identity" ] && [ "$found_identity" != "$identity" ]; then
          echo "signature-probe: $device contains $format $found_identity, not $identity"
          exit ${toString status.migration}
        fi
        exit ${toString status.presence}
      fi
      if [ -z "$signature_format" ]; then
        exit ${toString status.absence}
      fi
      echo "signature-probe: $device contains $signature_format, not $format"
      exit ${toString status.contradiction}
    else
      probe_status=$?
      if [ "$probe_status" -eq 2 ]; then
        exit ${toString status.absence}
      fi
      echo "error: signature-probe: blkid status $probe_status on $device" >&2
      exit 1
    fi
  '';
}
