# Squashfs

The adapter `squashfs` of the port `system.storage.pools.(pool).partitions.(partition).filesystem`:
a compressed file system that is read only, on the block device of its partition, such as the file
of the partition on an optical disc. As the root of the storage it is the lower layer of an overlay
whose upper layer lives in memory, so the root is writable while the partition stays as it was
written, and every change is gone at the next start.

It offers its realization in the channel `early` of the interface linux, so the initramfs of every
flavor mounts the root with six invocations of the phase `root`, after the phase `resumption` and
the work of every block device: the first mounts a tmpfs at `/layers/memory` of the size and the
mode of its setting `memory`, the second creates its directories `upper` and `work` and copies the
seed of the initramfs, the directory `/layers/seed` where an archive appended to the initramfs
brings one, into `upper`, so a file such as a host key reaches the root without the image, the
third mounts the squashfs through a loop device at `/layers/image`, retried while the device is not
yet there, the fourth mounts the overlay of both at `/mnt-root`, and the last two move the image
and the layer in memory below `/run/layers` of the new root through `layer_handoff` of the
platform, so `switch_root` finds no mount left in the old root. It loads the modules `loop`, `squashfs`
and `overlay`. A squashfs without a mount point is mounted nowhere, and any mount point beside the
root is an error, since the device of a partition on an optical disc exists only in the initramfs.

Its interface states its `writer`, the program `squashfs-writer`, which writes the tree of a
directory into a squashfs with the algorithm of its setting `compression` and every file owned by
root through `mksquashfs`, replacing the file it receives, so a writer of a disk knows no tool of
the format.

Its setting `memory` states the `size` of the layer in memory, `95%` of the memory by default, so a
system that lives in memory takes the closure of a whole generation to install, and its `mode`,
`0755` by default. Its setting `compression` is an algorithm of `mksquashfs`, `gzip`, `lz4`, `lzo`,
`xz` or `zstd`, each of which the kernel reads, `zstd` by default.
