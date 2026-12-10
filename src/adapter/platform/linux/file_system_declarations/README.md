# The declarations of the file systems

What the adapters of a format share, whether the file system is on a partition or on a volume of
a subpool: `ext4`, `btrfs`, `vfat` and `zfs`, each with its receivers and its implementation, and
`btrfs` and `zfs` with their settings, `zfs` only on a volume of the subpool `zfs`. The platform hands them to the declarations as
`platform.file_system_declarations`, a function of the core, the ports and the packages of the
adapter that calls it, so the adapter of a volume never imports the adapter of a partition. A pool
calls `vfat` itself for the EFI system partition that its firmware adds, since no partition of the
owner names it.

Every declaration states its `firmware_driver`, the driver of EfiFs that reads its format:
`ext2_x64.efi` for ext4, `btrfs_x64.efi` for btrfs, `zfs_x64.efi` for zfs, and none for vfat, which
the firmware reads itself. Its part `boot_file_system` hands the bootloader every mount point of the
file system with its root in the syntax of GRUB and that driver after the drivers of the device
below it. The declaration of zfs states as well the compatibility of its pool, which the check of
the boot files reads.
