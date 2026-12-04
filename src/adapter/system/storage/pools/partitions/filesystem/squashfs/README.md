# Squashfs

The adapter `squashfs` of the port `system.storage.pools.(pool).partitions.(partition).filesystem`:
a compressed file system that is read only, on the block device of its partition, such as the file
of the partition on an optical disc. As the root of the storage it is the lower layer of an overlay
whose upper layer lives in memory, so the root is writable while the partition stays as it was
written, and every change is gone at the next start.

The initramfs of every flavor mounts the root in four steps once the step `resumption` has run:
`root memory` mounts a tmpfs at `/layers/memory` that may grow to 95 percent of the memory, so a
system that lives in memory takes the closure of a whole generation to install, `root layers`
creates its directories `upper` and `work` and copies the seed of the initramfs, the directory
`/layers/seed` where an archive appended to the initramfs brings one, into `upper`, so a file
such as a host key reaches the root without the image, `root image` mounts the squashfs through a
loop device at `/layers/image` once the early step of its device has run, retried while the device
is not yet there, and `root` mounts the overlay of both at `/mnt-root`. It loads the modules `loop`, `squashfs`
and `overlay`. A squashfs without a mount point is mounted nowhere, and any mount point beside the
root is an error, since the device of a partition on an optical disc exists only in the initramfs.

Its interface states its `writer`, the program `squashfs-writer`, which writes the tree of a
directory into a squashfs with zstd and every file owned by root through `mksquashfs`, replacing the
file it receives, so a writer of a disk knows no tool of the format.
