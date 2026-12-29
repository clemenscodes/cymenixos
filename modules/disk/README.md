# Disks

## `raid.nix`

disko partitions the disks, creates the array and formats it. The generated entry of the file system
uses `/dev/md/<name>`, which `boot.swraid` creates at every start. `HOMEHOST any` assembles an array
whose host name differs, so that path exists before the mount.

## `zpool.nix`

`boot.zfs.enabled` needs `boot.supportedFilesystems.zfs`, whose merge silently drops attribute sets
of modules. The module therefore repeats the import of nixpkgs (`createImportService` in
`tasks/filesystems/zfs.nix`) and schedules the scrub itself, since `services.zfs.autoScrub` depends on
the same option.

- The rule `d` of tmpfiles creates the mount point where the pool is absent, and `z` corrects the
  permissions of the root of the data set after the mount.
- `nofail` lets a machine start without the pool, and `x-systemd.wants` mounts only after the import.
- `zpool scrub` returns at once, since the kernel scrubs. The script skips an absent pool and accepts
  a scrub that already runs.
- `extraPools` manages `zpool.cache` in case `boot.zfs.enabled` becomes true.

## `health.nix`

The notifier runs as root, finds the D-Bus address of every graphical session through
`/run/user/<uid>` and writes to the journal as well, so a fault without a session leaves a record. It
needs no part of systemd.

- The pool is polled, because the service of ZED also depends on `boot.zfs.enabled`. `zpool status -x`
  may call a pool healthy that has permanent data errors, so the script looks for those as well.
- smartd calls the notifier through `-M exec` and passes the fault in `SMARTD_*`. No mail is sent. The
  short test runs daily and the long test weekly.
