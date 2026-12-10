# ZFS

The adapter `zfs` of the port `system.storage.pools.(pool).partitions.(partition).subpool`: a
pool of ZFS of the `name` of the subpool on the partition of that name on every disk of the pool,
with its `layout`, `mirror`, `raidz1`, `raidz2` or `raidz3` across those partitions, or none for a
single disk or a stripe. Every volume is a dataset of the pool, `<name>/<volume>`, with the mount
point `legacy`, so its file system `zfs` mounts it where it states; a volume has no size, since
every dataset shares the space of the pool.

The pool has `ashift` 12, `compression` zstd, POSIX access lists, extended attributes in the
system attributes and no access times, and neither the pool nor a dataset mounts itself.

The adapter contributes the module set of ZFS of nixpkgs, `zfs.kernelModuleAttribute`, to the
kernel of every flavor, which builds it for its own kernel, the module `zfs` to the start of the
initramfs and the step `subpool <place>`, which imports the pool without mounting a dataset once
the devices are ready, retried while a disk has not appeared yet, and `zfs` to the programs of the
hierarchy.

Its `installation` states `zfs-probe`, which ends with absence where no partition has a member of
ZFS, with a contradiction where only some have one or where the members form no pool of its name,
and with presence otherwise, `zfs-creation`, which creates the pool where it does not exist and
refuses a partition that is not empty, `zfs-opening`, which imports the pool where it is not
imported, and `zfs-closing`, which exports it unless a dataset of it is mounted, such as the root
or the data at `/mnt/data` of the running system, since a running system never lets go of a pool it
uses, so `cymenixos install --plan` reads a running machine without disturbing it. For every volume it states `zfs-volume-probe` and
`zfs-volume-creation`, which find and create the dataset. Every program loads the module `zfs`
where the running kernel has not loaded it, from the modules of the running system or else from
the module set of ZFS built for the kernel of nixpkgs, so an installer of CymenixOS needs no
flavor with ZFS.

Its volumes are datasets, so its interface states the `volume_kind` `dataset`, and a volume that
is `ciphertext`, states a rule of growth or has a subpool below it is an error. Its `growth`, `zfs-growth`,
expands every device it receives into the pool with `zpool online -e`, so a pool of ZFS on an
encrypted volume of LVM grows once the volume and its opening grew, and its `free_space`,
`zfs-free-space`, prints the free bytes of the pool, by which the reserve of the volume below the
pool is measured, since every dataset shares that space.

A dataset is no device the firmware names, so the `firmware_drivers` of every dataset is none, and
its file system hands the bootloader no driver: boot files on a dataset reach the firmware through
copies on the EFI system partition alone.
