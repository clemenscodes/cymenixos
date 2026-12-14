{ cymenixos }:
let
  inherit (cymenixos) process;
  inherit (cymenixos.packages) busybox coreutils util-linux;
  run_directory = "/mnt-root/run";
  handoff_text = ''
    set -e
    if ! ${util-linux}/bin/mountpoint --quiet ${run_directory}; then
      ${util-linux}/bin/mount --mkdir --types tmpfs --options mode=0755 tmpfs ${run_directory}
    fi
    ${coreutils}/bin/mkdir --parents "$2"
    ${util-linux}/bin/mount --move "$1" "$2"
  '';
in
layer_directory:
process.invocation "${busybox}/bin/sh" [
  "-c"
  handoff_text
  "layer-handoff"
  layer_directory
  "${run_directory}${layer_directory}"
]
