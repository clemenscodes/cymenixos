# File system of a volume

The port `system.storage.pools.(pool).partitions.(partition).subpool.volumes.(volume).filesystem`:
the file system of a volume, with the same settings and the same interface as the file system of a
partition. It reads the block device of its volume from the interface of its subpool, and the root
of the storage, so the file system of the volume the root names is the root, as the file system of
a partition is.
