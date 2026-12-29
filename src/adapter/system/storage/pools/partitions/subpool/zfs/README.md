# ZFS

The adapter `zfs` of the port `system.storage.pools.(pool).partitions.(partition).subpool`: a
pool of ZFS of the `name` of the subpool on the partition of that name on every disk of the pool,
with its `layout`, `mirror`, `raidz1`, `raidz2` or `raidz3` across those partitions, or none for a
single disk or a stripe. Every volume is a dataset of the pool, `<name>/<volume>`, with the mount
point `legacy`, so its file system `zfs` mounts it where it states; a volume has no size, since
every dataset shares the space of the pool.

Its setting `properties` states the properties of the pool at its creation, in the words of ZFS
itself: `pool`, each passed to `zpool create` as `-o`, such as `ashift = "12"`, and `file_system`,
each passed as `-O` and inherited by every dataset, such as `compression = "zstd"` or `atime =
"off"`. Both are empty by default, so ZFS chooses every property itself. The adapter states the
mount point `none` and `canmount` off itself, since neither the pool nor a dataset mounts itself,
and a pool retains the properties of its creation, so a change of the setting costs an installation.

The adapter offers its realization in the channels `drivers`, `early`, `root` and `unlocking` of
the interface linux, the last for every encrypted volume through `src/core/storage`: the module set of ZFS of nixpkgs, `zfs.kernelModuleAttribute`, for the kernel of every
flavor, which builds it for its own kernel, the module `zfs` for the start of the initramfs and the
work of the phase `block_device` at the stage `assembly` of its location, which imports the pool
without mounting a dataset once the devices of the location are present and open, retried while a
disk has not appeared yet, and `zfs` among the programs of the root.

Its `installation` states `zfs-probe`, which ends with absence where no partition has a member of
ZFS, with a contradiction where only some have one, where the members form no pool of its name or
where the pool of its name rests on other devices than the ones it receives, and with presence
otherwise. It imports a pool that is not imported yet with `zpool import -d` for every device it
receives, so it never imports another pool of the same name from another disk, compares the
real paths of the devices of the pool, which `zpool list -v -P -L` states, with the real paths of
those devices, and exports a pool it imported itself whose devices differ. The `installation`
states as well `zfs-creation`, which
creates the pool where it does not exist and
refuses a partition that is not empty, `zfs-opening`, which imports the pool where it is not
imported, and `zfs-closing`, which exports it unless a dataset of it is mounted, such as the root
or the data at `/mnt/data` of the running system, since a running system never lets go of a pool it
uses, so `cymenixos install --report` reads a running machine without disturbing it, and prints
`zfs-closing: <pool> exported` where it exports. For every volume it states `zfs-volume-probe` and
`zfs-volume-creation`, which find and create the dataset. Every program loads the module `zfs`
where the running kernel has not loaded it, from the modules of the running system or else from
the module set of ZFS built for the kernel of nixpkgs, so an installer of CymenixOS needs no
flavor with ZFS.

Its volumes are datasets, so its interface states the `volume_kind` `dataset`, and a volume that
is encrypted, states a rule of growth or has a subpool below it is an error. Its `growth`, `zfs-growth`,
expands every device it receives into the pool with `zpool online -e`, so a pool of ZFS on an
encrypted volume of LVM grows once the volume and its opening grew, and its `free_space`,
`zfs-free-space`, prints the free bytes of the pool, by which the reserve of the volume below the
pool is measured, since every dataset shares that space.

Every dataset states the `firmware_drivers` of the container device of the pool, the `device` the
core hands it, a partition or a volume of an enclosing subpool, and none where the firmware cannot
see it, such as a volume of LUKS; its file system adds `zfs_x64.efi`, and EfiFs, with the patch of
the package `efifs` of the platform, finds every other vdev of the pool among the block devices of
the firmware, so a pool of several disks, striped or with raidz, is read as well.

Its setting `compatibility`, none by default or `grub`, states the features the pool may use. With
`grub`, its creation installs the file `foreign_code/grub` at `/etc/zfs/compatibility.d/grub`, where
`zpool` looks for it, and creates the pool with `-o compatibility=grub`, and every machine of the
pool retains that file at the same location, so `zpool` reads the property there: the features of
`grub2-2.12` of OpenZFS and `zstd_compress`, which GRUB 2.14 and EfiFs both read, so the pool may
use the compression zstd. Its interface states the compatibility, and boot files on a dataset of a
pool without it are an error of the check of the boot files, since neither GRUB nor the firmware reads a
pool with features beyond it. A pool retains the compatibility of its creation, so a change of the
setting costs an installation. Its interface states as well its `label`, the name of the pool, which
GRUB reads as the label of every member of the pool, so GRUB finds boot files on a dataset of the
pool by the name the machine declares.

Every dataset states its `layers`: those of the device below the pool, followed by the layer of the
pool for an image without the store, such as the unlocker of `linux_unlocker`, which imports the
pool from that device with `zpool import -N -f -d`, exports it before the image hands over, and
calls `zpool` and `zfs` of its part `early_programs`. Its kernel builds ZFS in through
`copy-builtin` of OpenZFS, with `CRYPTO_DEFLATE`, `EFI_PARTITION` and `PARTITION_ADVANCED`, and the
programs of autoconf, automake and libtool in the build.

An encrypted location that no selected adapter of the channel `unlocking` reads is an error, since the
adapter states that channel in `required_realizations`.

It offers in the channel `probes` of the interface `linux` the probe `pool`, the program
`zfs-pool-probe`, which finds the pool imported with the device of its container among its members,
`/dev/disk/by-label/<pool>` linked to a member and the link of every member below
`/dev/disk/by-uuid` linked to a member, since all members of a mirror share one identifier, so
the bootloader finds a pool of boot files by its label and its identifier.
