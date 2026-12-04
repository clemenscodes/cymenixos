# Memory

The adapter `memory` of the port `system.storage.pools.(pool)`: a pool that lives in the
initramfs itself, so a system started through kexec or from the network needs no disk. Every
partition of the pool is a file below `/memory/<pool>/partitions` in the initramfs, in the order of
its position, and the identifier of every partition is the path of that file below
`/memory/<pool>`, the identifier of the pool. The block device of a partition is that file, which
exists from the start of the initramfs, so no early step precedes it.

A role of the pool that no disk of `system.hardware.disks.(disk)` states is an error at its
position in `disks`, through the check of `src/core/storage`, and a partition whose `encryption` is
`ciphertext` is an error, since no factor would open it.
