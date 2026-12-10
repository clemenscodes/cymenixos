# Firmware driver

The contribution every declaration of a file system adds to the bootloader for the drivers of UEFI
through which the firmware reads it: the `firmware_drivers` of the block device below it, such as
the volume driver that the subpool `lvm` states for each of its volumes, followed by the driver of
EfiFs of its own format, its `firmware_driver`: `ext2_x64.efi` for ext4, `btrfs_x64.efi` for btrfs
and `zfs_x64.efi` for zfs, and none for vfat, which the firmware reads itself. It states them with
every mount point of the file system, its own and those of its subvolumes, and the bootloader loads
the drivers of the file system whose mount point is the mount point of its boot files. That set
also tells the bootloader that the firmware reads its boot files, even where it is empty, as for
vfat on a partition.

A device whose `firmware_drivers` is none, such as a volume of LUKS that the unlocking opens or a
dataset of ZFS, which has no device path the firmware names, hides the file system from the
firmware, and the file system contributes nothing, as one without a mount point.
