# The gate of ZFS

An installer in QEMU installs a target of UEFI onto blank disks: a partition `boot` with a volume
group of LVM whose volume `boot` is ext4 at `/boot`, and a partition `vault` with a pool of ZFS
whose datasets are `root` at `/`, with the lifetime `start`, `nix` at `/nix` and `persist` at
`/persist`. The gate is a function of the count of disks and the layout of the pool, so
`zfs_installation_1` installs onto one disk without a layout and `zfs_installation_3` onto three
disks with `raidz1`. `cymenixos install` and `cymenixos install --plan` after it must end with 0.
The target must then boot alone through OVMF twice: the first start writes `/persist/marker` and
`/marker`, and the second must find the first and not the second, since the initramfs returns the
dataset `root` to its empty snapshot at every start, and where the gate states a layout, the pool
must have a vdev of that layout.
