# GPT

The adapter `gpt` of the port `system.storage.pools.(pool)`: a GUID partition table on every disk
of the pool, through `platform.pool_layout`, with every partition of the pool in the order of its
position and its type GUID: `c12a7328-f81f-11d2-ba4b-00a0c93ec93b` for the EFI system partition
and `21686148-6449-6e6f-744e-656564454649` for the BIOS boot partition that a bootloader names in
the channel `boot_partitions`, which the adapter reads, and `0fc63daf-8483-4772-8e79-3d69d8477de4`
for every other partition, so no machine states a GUID of a type and no partition a role. The identifier of every
copy of a partition is its unique GUID, which the kernel states as `PARTUUID`, a digest of the
serial of its disk, the name of its pool and the name of the partition, so it never changes and no
two disks share one, not even an installer and the disk it installs that both name their pool
`system`. The name of a partition is its label. A table `gpt` retains the code of a bootloader for
the BIOS in a BIOS boot partition, never in a gap, so a location of the BIOS boot that names no
partition of the pool is an error.

The setting `partition_reference` states how the machine finds a partition: by its `identifier` by
default, the copy on the first disk of the pool, so the block device of a partition is
`PARTUUID=<identifier>`, or by its `label`, `PARTLABEL=<name>`, so a disk that another installer
partitioned, whose identifiers are its own, is adopted as it is wherever the names of its
partitions are the names of the pool. Since every disk of a pool has the same partitions, a
reference by label on a pool of several disks is ambiguous and an error at the setting.

A role of the pool that no disk of `system.hardware.disks.(disk)` states is an error at its
position in `disks`, through the check of `src/core/storage`. Every partition whose `encryption` is
true is offered in the channel `unlocking` of the interface linux as its location, the names of its pool and of the partition, with the
device of its copy on every disk by the reference of the pool,
`/dev/disk/by-partuuid/<identifier>` or `/dev/disk/by-partlabel/<partition>`, so the unlocking
opens it. An EFI system partition has the file system the machine declares for it, such as vfat at
`/efi`, as every partition does. Every partition is a device the firmware sees with no driver.

Its interface states the table of every disk, which the command line `cymenixos` arranges, compares
and writes, as the family `layout` beside it states.

An encrypted location that no selected adapter of the channel `unlocking` reads is an error, since the
adapter states that channel in `required_realizations`.

It offers in the channel `probes` of the interface `linux` the probe `partition_labels`, the program
`gpt-label-probe`, which finds every partition of the system linked at
`/dev/disk/by-partlabel/<name>`; a foreign partition retains its own label and is left out.
