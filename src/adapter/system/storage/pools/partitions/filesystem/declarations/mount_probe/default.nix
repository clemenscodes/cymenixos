{ cymenixos }:
let
  inherit (cymenixos) process;
  inherit (cymenixos.packages) coreutils util-linux writeShellApplication;
  program = writeShellApplication {
    name = "mount-probe";
    runtimeInputs = [
      coreutils
      util-linux
    ];
    text = ''
      mount_point="$1"
      format="$2"
      source="$3"
      owner="$4"
      if ! mountpoint --quiet "$mount_point"; then
        echo "probe: $mount_point is no mount point"
        exit 1
      fi
      mounted_format=$(findmnt --noheadings --output FSTYPE --mountpoint "$mount_point")
      if [ "$mounted_format" != "$format" ]; then
        echo "probe: $mount_point has the format $mounted_format, not $format"
        exit 1
      fi
      if [ -n "$source" ]; then
        mounted_source=$(findmnt --noheadings --output SOURCE --mountpoint "$mount_point")
        if [ "$mounted_source" != "$source" ]; then
          echo "probe: $mount_point mounts $mounted_source, not $source"
          exit 1
        fi
      fi
      if [ -n "$owner" ]; then
        mounted_owner=$(stat --format %U "$mount_point")
        if [ "$mounted_owner" != "$owner" ]; then
          echo "probe: $mount_point belongs to $mounted_owner, not $owner"
          exit 1
        fi
      fi
    '';
  };
  argument_text = value: if value == null then "" else value;
in
{
  format,
  mount_point,
  source ? null,
  owner ? null,
}:
if mount_point == null then
  [ ]
else
  [
    {
      probes = [
        {
          name = "file_system";
          invocation = process.invocation "${program}/bin/mount-probe" [
            mount_point
            format
            (argument_text source)
            (argument_text owner)
          ];
          expectation = "${mount_point} mounted as ${format}";
        }
      ];
    }
  ]
