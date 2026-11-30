{
  coreutils,
  process,
  util-linux,
}:
let
  inherit (process) program_step;
in
{
  steps = [
    (program_step "swap_release" "${util-linux}/bin/swapoff" [ "--all" ] [ ])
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
      ]
      [ "disk_synchronization" ]
    )
    (program_step "root_protection" "${util-linux}/bin/mount"
      [
        "--options"
        "remount,ro"
        "/"
      ]
      [ "file_system_release" ]
    )
  ];
}
