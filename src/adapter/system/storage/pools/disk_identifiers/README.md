# Disk identifiers

The family `disk_identifiers` beside the adapters of `system.storage.pools.(pool)`, which `gpt` and
`mbr` read from `cymenixos.tree.families."system/storage/pools/disk_identifiers"`: the identifiers
a pool writes onto a disk, derived from the serial
of the disk, the name of its pool and the name of a partition, so they never change and no two
disks share one: `partition`, a GUID of version 4, `disk`, the GUID of a table, and `signature`,
the eight hexadecimal digits of a disk of MBR. Each is the digest SHA-256 of the words
`cymenixos`, the kind and the names, so a machine retains its disks across every generation.
