# The declarations of the file systems

What the adapters of a format share, whether the file system is on a partition or on a volume of
a subpool: `ext4`, `btrfs`, `vfat` and `zfs`, each with its channels, its settings and its
implementation, `zfs` only on a volume of the subpool `zfs`. They are the family `declarations`
beside the adapters of the file system of a partition, which every one of them and every
adapter of the file system of a volume reads from `cymenixos.tree.families`, so the adapter of a volume never imports the adapter of a partition. An EFI
system partition is a partition the machine declares with the file system `vfat`, as any other.

Every declaration states its `firmware_driver`, the driver of EfiFs that reads its format:
`ext2_x64.efi` for ext4, `btrfs_x64.efi` for btrfs, `zfs_x64.efi` for zfs, and none for vfat, which
the firmware reads itself. Its part `boot_file_system` hands the bootloader every mount point of the
file system with its root in the syntax of GRUB, that driver after the drivers of the device
below it, and the `entries` of its location, its pool, its partition and its volume, so a bootloader
finds the file system of the partition it names, such as its EFI system partition. The declaration of zfs states as well the compatibility of its pool, which the check of
the boot files reads. Its interface states its `mount_stage`: `initramfs` for btrfs and zfs and
for the root of ext4, whose mounts are invocations of the initramfs, and `start` for every other
ext4 and every vfat, which a mount of the activation mounts, so the persistence knows where its
location is mounted, and btrfs and zfs hand the stage `initramfs` to the bootloader through
`boot_file_system` as well, so nothing of the start
waits for a mount of the initramfs.

Every file system declares its identity, by which GRUB finds it on any disk: ext4 and btrfs their
setting `uuid`, vfat its setting `volume_identifier`, each checked by the part `identity`, and zfs
the name of its pool, which the subpool `zfs` states as its `label`. Each declaration creates and
writes its file system with that identity, its probe reports the migration where the device
has the format with another identity, and its migration gives the device the declared one:
`tune2fs -U` for ext4, `btrfstune -U` for btrfs, beside the conversion of an ext4, and `mlabel -N`
for vfat. Its part `boot_file_system` hands the identity to the bootloader, the kind `uuid` or
`label` with its value, and none where the file system declares none.

Every declaration offers in the channel `probes` of the interface `linux` the probe of its mount
point through the part `mount_probe`: the mount point mounted with its format, from the dataset
where the file system is a dataset of ZFS other than the root, and owned by the owner the
configuration states.
