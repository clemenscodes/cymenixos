# The declaration of vfat

What the adapters `vfat` of a partition share with the EFI system partition that the firmware
`uefi` of a pool adds: their channels and their implementation, which receives the block device of
its file system as `device`. FAT32 contains no root, so a vfat at `/` is an error. Every other mount
point is a mount of the activation in the channel `root`, which the init mounts after the mount of
every mount point above it, such as `/boot` before `/boot/efi`, with the modules `vfat`, `nls_cp437` and `nls_iso8859_1` that
the initramfs loads, and a file system without a mount point is mounted nowhere.
Before each mount the start repairs it through the part `repair`.

Its label is the `file_system_label` of `platform.location_devices`, the name of its partition or the path
of its volume, in upper case, cut to the 11 characters FAT retains.

Its interface states its `writer`, the program `vfat-writer`, which formats the file it receives
as FAT32 at the size of that file and copies the tree of the directory it receives into it through
`mcopy`, so the image of a disk fills the EFI system partition and a `/boot` of FAT for limine
without a running kernel.

Its interface states its `installation`: `vfat-probe`, which finds FAT on a device through
`signature-probe`, `vfat-creation`, which formats the device as FAT32 with its label, and
`vfat-mount`, which mounts the device with its options at a mount point below the root it
receives, and `vfat-growth`, which grows the file system to its grown device while it is unmounted:
it unmounts every mount point of the device, grows the file system with `fatresize` to the device
less one MiB, since `fatresize` refuses the whole device and its size `max` on a device without a
partition table, such as a volume of LVM, and mounts the device again at every mount point with the
options it had, so `/boot` stays mounted where it was. `mkfs.vfat` prints its version on every start, so both retain its output and print it only
with an error.

It supports the interface `linux` of the kernel and offers its realization in the channels
`early`, `root` and `boot` of the interface `linux`: the work of the initramfs, the work of the
root of its flavor and the file systems of the bootloader.
