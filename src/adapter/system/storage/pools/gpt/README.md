# GPT

The adapter `gpt` of the port `system.storage.pools.(pool)`: a GUID partition table on every disk
of the pool, through `platform.pool_layout`. The partitions the firmware of the pool adds come
first, then every partition of the pool in the order of its position. The identifier of every
copy of a partition is its unique GUID, which the kernel states as `PARTUUID`, a digest of the
serial of its disk, the name of its pool and the name of the partition, so it never changes and no
two disks share one, not even an installer and the disk it installs that both name their pool
`system`. The name of a partition is its label.

The setting `partition_reference` states how the machine finds a partition: by its `identifier` by
default, the copy on the first disk of the pool, so the block device of a partition is
`PARTUUID=<identifier>`, or by its `label`, `PARTLABEL=<name>`, so a disk that another installer
partitioned, whose identifiers are its own, is adopted as it is wherever the names of its
partitions are the names of the pool. Since every disk of a pool has the same partitions, a
reference by label on a pool of several disks is ambiguous and an error at the setting.

A role of the pool that no disk of `system.hardware.disks.(disk)` states is an error at its
position in `disks`, through the check of `src/core/storage`, and the pool then contributes
nothing. Every partition whose `encryption` is `ciphertext` is contributed to
`system.storage.unlocking` as its place, the names of its pool and of the partition, with the
device of its copy on every disk by the reference of the pool,
`/dev/disk/by-partuuid/<identifier>` or `/dev/disk/by-partlabel/<partition>`, so the unlocking
opens it. The EFI system partition has the file system
of its firmware, whose mount at `/efi` the pool contributes to the initramfs and the hierarchy, and
whose reading by the firmware, with no driver, to the bootloader. Every partition is a device the
firmware sees with no driver.

Its interface states the table of every disk, which the command line `cymenixos` places, compares
and writes, as `platform.pool_layout` states.
