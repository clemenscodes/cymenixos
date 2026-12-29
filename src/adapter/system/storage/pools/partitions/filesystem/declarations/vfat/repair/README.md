# Repair

The program `vfat-repair`, which the start runs on a FAT before it mounts it. A machine that loses
its power during a write leaves a FAT whose chains do not fit its files, and the kernel then turns
the whole file system read-only at the next write. The program repairs it with `fsck.fat -a` and
prints what it repaired. It never touches a mounted device, fails only where the device is absent,
so its invocation is retried until the device appears, and leaves a FAT that `fsck.fat` cannot
repair to the mount after it, with an error.
