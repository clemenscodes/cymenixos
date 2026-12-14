# Boot file system

The value of the channel `boot` that every declaration of a file system offers the bootloader for
every one of its mount points, as `file_systems` of the work of the bootloader: the mount point,
its `root`, the path of that mount point in the syntax in which GRUB, and the firmware through the drivers of EfiFs,
which are the readers of GRUB, name a file of the file system, and its `firmware_drivers`.

The root is empty where the root of the file system is mounted, as for ext4, vfat and the top level
of btrfs, `/<subvolume>` for a subvolume of btrfs, since GRUB starts every path at the top level and
walks into a subvolume as into a directory, and `/<volume>@` for a dataset of ZFS, since GRUB names
a file of a dataset by the name of the dataset below its pool, an `@` and the path in it.

The drivers are the `firmware_drivers` of the block device below the file system, such as the
volume driver that the subpool `lvm` states for each of its volumes or the drivers of the vdevs of a
pool of ZFS, followed by the driver of EfiFs of its own format, its `firmware_driver`:
`ext2_x64.efi` for ext4, `btrfs_x64.efi` for btrfs and `zfs_x64.efi` for zfs, and none for vfat,
which the firmware reads itself. A device whose `firmware_drivers` is none, such as a volume of LUKS
that the unlocking opens, hides the file system from the firmware, and its drivers are none as
well, while GRUB still learns its root. A file system without a mount point offers nothing.

It hands on the `layers` of the block device, the early layers that make the device present in an
image without the store, and the `early_mount` its declaration states, the layer that mounts the
file system read only at the directory its opening receives, none by default, so a bootloader that
reads its boot files itself, as `linux_unlocker` does, opens the device and mounts the file system
without knowing the tools of the storage: `mount` for ext4, with `EXT4_FS` built into the kernel of
the image, and `mount -t zfs` of the dataset for zfs, whose pool the layers import.
