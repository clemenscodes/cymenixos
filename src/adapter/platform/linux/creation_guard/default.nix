{ cymenixos }:
{
  program_name,
  format,
  device ? "$device",
}:
let
  status = cymenixos.storage.installation_status;
in
''
  if signature-probe "${device}" ${format}; then
    exit 0
  else
    guard_status=$?
  fi
  if [ "$guard_status" -ne ${toString status.absence} ]; then
    echo "error: ${program_name}: ${device} is not empty, refused" >&2
    exit 1
  fi
''
