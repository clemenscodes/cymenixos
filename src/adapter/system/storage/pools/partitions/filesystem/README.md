# File system

The port `system.storage.pools.(pool).partitions.(partition).filesystem`: the file system of a
partition with its mount point, none where only parts of it are mounted, such as the subvolumes of
btrfs, the options of every mount of it, and its `owner`, the account the root of the mounted file
system belongs to, such as the account that retains data there, which an invocation of every
activation gives it once the accounts exist, none by default. Its structures are those of `src/core/storage`,
which the file system of a volume shares.

It reads the block device of its partition: where the collection of the partitions of its pool
states the partition as encrypted, the device that `system.storage.unlocking` opens for the location
of the partition, whose name `opened_device` of `platform.location_devices` decides, else the device of the
partition that its pool states. A ciphertext partition on a machine without an unlocking is an
error at `system.storage.pools.<pool>.realization.unlocking`, since its pool requires a reader of
its channel `unlocking`. It reads the root of the storage, and the file system the root names is the root, which
the initramfs mounts at `/`, so it states no mount point of its own, and no other file system
states the mount point `/`. Its interface states its format, its device, its mount point, `/` for
the root, and the mount point of every subvolume.
