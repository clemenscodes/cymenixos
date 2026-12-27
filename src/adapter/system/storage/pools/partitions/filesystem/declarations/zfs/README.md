# ZFS

The declaration `zfs` of a dataset of a pool of ZFS, which the adapter `zfs` of the file system of
a volume uses. Its device is the name of the dataset, such as `vault/root`, which the subpool `zfs`
creates with the mount point `legacy`. Its installation states `zfs-file-system-probe`,
`zfs-file-system-creation` and `zfs-file-system-mount`, and its setting `lifetime` decides whether
the creation takes the snapshot `empty` and the initramfs returns the dataset to it at every start,
which its interface states in `renewed_mount_points`.
In the initramfs, the dataset follows the import of its pool, in the phase `root` where its mount
point is `/` and in the phase `mounts` otherwise: the rollback where its lifetime is `start`, then
`mkdir` and `mount.zfs` below `/sysroot`.

It supports the interface `linux` of the kernel and offers its realization in the channels
`early`, `root` and `boot` of the interface `linux`: the work of the initramfs, the work of the
root of its flavor and the file systems of the bootloader.
