# Partitions

The port `system.storage.pools.(pool).partitions.(partition)`: a partition of a pool, with its
position on the disks of its pool, the lowest first, its size, or none for the remainder of its
disks, its `purpose`, `data` by default or `boot_code` for the code of a bootloader that its firmware
starts from the disk, and its `encryption`: `plaintext` by default, or `ciphertext`, so the partition contains
encrypted data that `system.storage.unlocking` opens before anything reads it. Its identifier
follows from the names of its pool and of the partition, so it never changes. A partition has
nothing to implement: its pool writes it. Below it is either a file system or a subpool.
