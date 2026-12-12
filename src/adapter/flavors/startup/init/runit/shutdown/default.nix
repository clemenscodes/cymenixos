{
  busybox,
  coreutils,
  kexec-tools,
  process,
  termination_delay,
  util-linux,
}:
let
  inherit (process) program_step;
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
{
  steps = [
    (program_step "process_termination" "${busybox}/bin/busybox"
      [
        "sh"
        "-c"
        termination_text
      ]
      [ ]
    )
    (program_step "swap_release" "${util-linux}/bin/swapoff"
      [ "--all" ]
      [
        "process_termination"
      ]
    )
    (program_step "disk_synchronization" "${coreutils}/bin/sync"
      [ ]
      [
        "swap_release"
      ]
    )
    (program_step "file_system_release" "${util-linux}/bin/umount"
      [
        "--all"
        "--read-only"
        "--types"
        "nooverlay"
      ]
      [ "disk_synchronization" ]
    )
    (program_step "root_protection" "${busybox}/bin/busybox"
      [
        "sh"
        "-c"
        protection_text
      ]
      [ "file_system_release" ]
    )
    (program_step "kexec_start" "${busybox}/bin/busybox"
      [
        "sh"
        "-c"
        kexec_text
      ]
      [ "root_protection" ]
    )
  ];
}
