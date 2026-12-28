# The declaration of btrfs

What the adapters `btrfs` of a partition and of a volume share: their settings, their channels
and their implementation, which receives the block device of its file system as `device`.

The setting `subvolumes` states every subvolume of the file system by its name, such as `root` or
`var/log`, each with its mount point, its `options` and its `lifetime`. The initramfs mounts every
subvolume below `/sysroot` with the options of the file system and its own, after the resumption
of a hibernation: the subvolume at `/` in the phase `root`, and every other one in the phase
`mounts` after it, each after the mount points that enclose it. A subvolume that lives from the
start is renewed right before its mount, in the same phase. Where the
file system has a mount point, the initramfs mounts the top of the file system there. The file
system that the root of the storage names has the mount point `/`, so its top is the root, unless
one of its subvolumes states the mount point `/`: that subvolume is then the root, and the top
mounts nowhere. A subvolume at `/` in a file system that is no root, and a second one in the
root, are errors at the mount point of the subvolume. Every mount retries while its device is not
yet there.

The `lifetime` of a subvolume is `installation` by default, so its content lasts from the
installation on, or `start`, so its content lasts a single start: the initramfs then mounts the
top of the file system, deletes the subvolume with every subvolume beneath it, creates it empty and
unmounts the top again, before it mounts the subvolume. The interface states the mount points of
such subvolumes in `renewed_mount_points`.

The initramfs loads `btrfs` and, before it, the modules of every checksum btrfs may use,
`crc32c`, `xxhash64`, `sha256` and `blake2b-256`, which btrfs requests only once it mounts and
which the closure of the modules does not follow on its own, since they are soft dependencies. The
running system receives the tools of `btrfs-progs`.

Its interface states its `writer`, the program `btrfs-writer`, which gives every file of the
directory it receives to root, moves the content of the mount point of every subvolume into the
directory of that subvolume, and writes the file system with every subvolume and the label of its
partition or its volume into the file it receives, at the size of that file, through
`mkfs.btrfs`, so a writer of a disk knows no tool of the format. Where the file system of the
build clones the file it receives, the writer clones the data of every file into the image
instead of copying it, so a store of many gigabytes becomes a file system in seconds. `mkfs.btrfs`
runs outside the preload of fakeroot, in a namespace of users in which the build is root: it reads the owner of every file through
`nftw` of glibc, which no fakeroot intercepts, so without the namespace every file of the image,
the store included, would belong to the user of the build, and a program that trusts only files of
root, such as the dispatcher of NetworkManager, would refuse them.

Where a subvolume states the mount point `/`, the writer first moves the content of the mount
point of every other subvolume aside into the directory of that subvolume, leaving the empty mount
point behind, then moves the rest of the directory into the directory of the subvolume at `/`, so
the top of the file system contains the subvolumes alone and the subvolume at `/` the root.

Its interface states its `installation`: `btrfs-probe`, which finds btrfs on a device through
`signature-probe` and ends with incompleteness where a subvolume is missing, `btrfs-creation`,
which writes the file system with its label where the device has none and creates every missing
subvolume, and `btrfs-mount`, which mounts the top or a subvolume at the mount point it receives
below the root it receives, with the options the initramfs mounts it with, and `btrfs-growth`, which
mounts the top and grows the file system to its device with `btrfs filesystem resize max`. Where
the device contains an ext4 with blocks of 4096 bytes, `btrfs-probe` ends with the status
`migration`, and `btrfs-conversion`, the `migration` of its installation, checks it with `e2fsck`,
converts it in location with `btrfs-convert`, deletes the image of the old file system that the
conversion retains and creates every missing subvolume, so the content stays. `btrfs-shrinkage`
mounts the top and shrinks the file system by the bytes it receives.

Its interface states its `swap_file`: `btrfs-swap-file-creation` creates a swap file at the path
and of the size it receives through `btrfs filesystem mkswapfile`, which retains the file out of
copy on write and compression, and `btrfs-swap-file-offset` prints the offset of the swap file at
the path it receives through `btrfs inspect-internal map-swapfile --resume-offset`, the offset the
kernel resumes a hibernation from, so the swap knows no tool of btrfs.

It supports the interface `linux` of the kernel and offers its realization in the channels
`early`, `root` and `boot` of the interface `linux`: the work of the initramfs, the work of the
root of its flavor and the file systems of the bootloader.
