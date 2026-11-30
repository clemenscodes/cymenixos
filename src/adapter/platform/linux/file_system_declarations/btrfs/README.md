# The declaration of btrfs

What the adapters `btrfs` of a partition and of a volume share: their settings, their receivers
and their implementation, which receives the block device of its file system as `device`.

The setting `subvolumes` states every subvolume of the file system by its name, such as `root` or
`var/log`, each with its mount point, its `options` and its `lifetime`. The initramfs mounts every
subvolume below `/mnt-root` with the options of the file system and its own, after the resumption
of a hibernation: the subvolume at `/` by the step `root`, and every other one after it. Where the
file system has a mount point, the initramfs mounts the top of the file system there. The file
system that the root of the storage names has the mount point `/`, so its top is the root, unless
one of its subvolumes states the mount point `/`: that subvolume is then the root, and the top
mounts nowhere. A subvolume at `/` in a file system that is no root, and a second one in the
root, are errors at the mount point of the subvolume. Every mount retries while its device is not
yet there.

The `lifetime` of a subvolume is `installation` by default, so its content lasts from the
installation on, or `start`, so its content lasts a single start: the initramfs then mounts the
top of the file system, deletes the subvolume with every subvolume beneath it, creates it empty and
unmounts the top again, before it mounts the subvolume.

The initramfs loads `btrfs` and, before it, the modules of every checksum btrfs may use,
`crc32c`, `xxhash64`, `sha256` and `blake2b-256`, which btrfs requests only once it mounts and
which the closure of the modules does not follow on its own, since they are soft dependencies. The
running system receives the tools of `btrfs-progs`.
