# GPT

The adapter `gpt` of the port `system.storage.pools.(pool)`: a GUID partition table on every disk
of the pool, with every partition of the pool in the order of its position, and the identifier of
every partition as its unique GUID, which the kernel states as `PARTUUID`. The block device of a
partition is `PARTUUID=<identifier>`, which `mount` resolves itself.

A role of the pool that no disk of `system.hardware.disks.(disk)` states is an error at its
position in `disks`, through the check of `src/core/storage`, and the pool then contributes
nothing. Every partition whose `encryption` is `ciphertext` is contributed to
`system.storage.unlocking` with the names of its pool and of the partition and its identifier, so
the unlocking opens it.
