# The declaration of ext4

What the adapters `ext4` of a partition and of a volume share: their channels and their
implementation, which receives the block device of its file system as `device`. The root is
mounted in the initramfs by its device in the phase `root`, after the phase `resumption`, so a
machine that hibernated resumes before anything touches its root, and after the work of every
block device. The mount is retried while its device is not yet there. Every other mount point is a
mount of the activation in the channel `root`, which the init mounts after the mount of every mount
point above it, such as `/boot` before `/boot/efi`, and a file system without a mount point is
mounted nowhere.

Its interface states its `writer`, the program `ext4-writer`, which gives every file of the
directory it receives to root and writes the file system with the label of its partition or the
path of its volume into the file it receives, at the size of that file, through `mke2fs`, so a writer of a
disk knows no tool of the format.

Its interface states its `installation`: `ext4-probe`, which finds ext4 on a device through
`signature-probe`, `ext4-creation`, which writes the file system with the label of its partition or
the path of its volume onto the device with blocks of 4096 bytes, which `btrfs-convert` requires, `ext4-mount`, which mounts the device with its options at a mount
point below the root it receives, and `ext4-growth`, which grows the file system to its device
with `resize2fs`, after a check by `e2fsck` where the device is not mounted, and `ext4-shrinkage`,
which checks the file system and shrinks it by the bytes it receives with `resize2fs`.

It supports the interface `linux` of the kernel and offers its realization in the channels
`early`, `root` and `boot` of the interface `linux`: the work of the initramfs, the work of the
root of its flavor and the file systems of the bootloader.
