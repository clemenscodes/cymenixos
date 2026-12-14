{
  busybox,
  coreutils,
  kexec-tools,
  process,
  termination_delay,
  util-linux,
}:
let
  inherit (process) invocation;
  termination_text = ''
    ${busybox}/bin/busybox killall5 -15
    ${busybox}/bin/busybox sleep ${termination_delay}
    ${busybox}/bin/busybox killall5 -9
    exit 0
  '';
  kexec_text = ''
    kexec_state=/sys/kernel/kexec_loaded
    if [ ! -e "$kexec_state" ]; then
      ${busybox}/bin/busybox mount -t sysfs sysfs /sys
    fi
    if [ -r "$kexec_state" ] && [ "$(${busybox}/bin/busybox cat "$kexec_state")" = 1 ]; then
      echo "runit: kexec into the loaded kernel"
      exec ${kexec-tools}/bin/kexec --exec
    fi
  '';
  protection_text = ''
    root_record=$(${util-linux}/bin/findmnt --noheadings --types nooverlay --mountpoint /)
    if [ -n "$root_record" ]; then
      exec ${util-linux}/bin/mount --options remount,ro /
    fi
  '';
in
[
  (invocation "${busybox}/bin/busybox" [
    "sh"
    "-c"
    termination_text
  ])
  (invocation "${util-linux}/bin/swapoff" [ "--all" ])
  (invocation "${coreutils}/bin/sync" [ ])
  (invocation "${util-linux}/bin/umount" [
    "--all"
    "--read-only"
    "--types"
    "nooverlay,proc,sysfs,devtmpfs,devpts"
  ])
  (invocation "${busybox}/bin/busybox" [
    "sh"
    "-c"
    protection_text
  ])
  (invocation "${busybox}/bin/busybox" [
    "sh"
    "-c"
    kexec_text
  ])
]
