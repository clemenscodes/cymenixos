# ZFS

The adapter `zfs` of the port
`system.storage.pools.(pool).partitions.(partition).subpool.volumes.(volume).filesystem`: the
dataset of a volume of the subpool `zfs`, mounted with `mount.zfs` at its `mount_point`, since the
subpool creates every dataset with the mount point `legacy`. Its setting `lifetime` is
`installation` by default; with `start`, the creation takes the snapshot `empty` of the dataset
once, and the initramfs returns the dataset to it at every start before it mounts it, as a
subvolume of `btrfs` with the same lifetime is created anew, so only what another dataset retains
outlives a start. The probe ends with absence where the dataset is missing and with
incompleteness where a dataset of the lifetime `start` lacks its snapshot. The dataset is the
device of the volume, such as `vault/root`, so it has no writer: an image of a disk never contains
a pool of ZFS.
