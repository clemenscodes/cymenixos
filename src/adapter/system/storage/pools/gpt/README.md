# GPT

The adapter `gpt` of the port `system.storage.pools.(pool)`: a GUID partition table on every disk
of the pool, with every partition of the pool in the order of its position, and the identifier of
every partition as its unique GUID, which the kernel states as `PARTUUID`, and its name as the
label of the partition. The setting `partition_reference` states how the machine finds a
partition: by its `identifier` by default, so the block device of a partition is
`PARTUUID=<identifier>`, or by its `label`, `PARTLABEL=<name>`, so a disk that another installer
partitioned, whose identifiers are its own, is adopted as it is wherever the names of its partitions are
the names of the pool. `mount` resolves either itself. Since every disk of a pool has the same
partitions, a reference by label on a pool of several disks is ambiguous and an error at the
setting.

A role of the pool that no disk of `system.hardware.disks.(disk)` states is an error at its
position in `disks`, through the check of `src/core/storage`, and the pool then contributes
nothing. Every partition whose `encryption` is `ciphertext` is contributed to
`system.storage.unlocking` with the names of its pool and of the partition, its identifier and the
reference of the pool, so the unlocking opens it.
