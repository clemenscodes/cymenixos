# ISO 9660

The adapter `iso9660` of the port `system.storage.pools.(pool)`: an optical disc with the file
system ISO 9660, on which every partition of the pool is a file below the directory `partitions`,
in the order of its position, and the identifier of every partition is the path of that file on
the disc. The identifier of the pool is the volume identifier of the disc, `cymenixos-` and a
digest of the name of the pool, so it never changes, and the initramfs finds the disc by it.

The block device of a partition is its file below `/media/<pool>` in the initramfs, which exists
once the early work of the phase `block_device` at the stage `presence` of the location of the pool
has run. That work follows the settlement of the devices and mounts the disc read only by its
volume identifier, retried while the drive has not yet appeared, and the adapter offers it as its
realization in the channel `early` of the interface linux, for the initramfs of every flavor, with the modules `sr_mod` and `isofs`, which
read an optical drive and its file system.

A role of the pool that no disk of `system.hardware.disks.(disk)` states is an error at its
position in `disks`, through the check of `src/core/storage`, and a partition whose `encryption` is
true is an error, since an optical disc retains its partitions in plaintext. A pool with an
error offers nothing in the channel `early`.
