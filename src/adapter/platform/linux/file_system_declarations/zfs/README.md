# ZFS

The declaration `zfs` of a dataset of a pool of ZFS, which the adapter `zfs` of the file system of
a volume uses. Its device is the name of the dataset, such as `vault/root`, which the subpool `zfs`
creates with the mount point `legacy`. Its installation states `zfs-file-system-probe`,
`zfs-file-system-creation` and `zfs-file-system-mount`, and its setting `lifetime` decides whether
the creation takes the snapshot `empty` and the initramfs returns the dataset to it at every start.
In the initramfs, the dataset follows the import of its pool: the rollback where its lifetime is
`start`, then `mkdir` and `mount.zfs` below `/mnt-root`, since the initramfs contains the programs
of its steps without the interpreter of a script.
