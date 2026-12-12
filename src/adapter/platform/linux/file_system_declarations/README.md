# The declarations of the file systems

What the adapters of a format share, whether the file system is on a partition or on a volume of
a subpool: `ext4`, `btrfs`, `vfat` and `zfs`, each with its receivers, its settings and its
implementation, `zfs` only on a volume of the subpool `zfs`. The platform hands them to the declarations as
`platform.file_system_declarations`, a function of the core, the ports and the packages of the
adapter that calls it, so the adapter of a volume never imports the adapter of a partition. An EFI
system partition is a partition the machine declares with the file system `vfat`, as any other.

Every declaration states its `firmware_driver`, the driver of EfiFs that reads its format:
`ext2_x64.efi` for ext4, `btrfs_x64.efi` for btrfs, `zfs_x64.efi` for zfs, and none for vfat, which
the firmware reads itself. Its part `boot_file_system` hands the bootloader every mount point of the
file system with its root in the syntax of GRUB, that driver after the drivers of the device
below it, and the `entries` of its place, its pool, its partition and its volume, so a bootloader
finds the file system of the partition it names, such as its EFI system partition. The declaration of zfs states as well the compatibility of its pool, which the check of
the boot files reads. Its interface states its `mount_plan`: `initramfs` for btrfs and zfs and
for the root of ext4, whose mounts are steps of the initramfs, and `start` for every other ext4
and every vfat, which a step of the start mounts, so the persistence knows where its location is
mounted, and btrfs and zfs hand the plan `initramfs` to the bootloader through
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
