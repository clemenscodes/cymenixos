# Partitions

The port `system.storage.pools.(pool).partitions.(partition)`: a partition of a pool, with its
position on the disks of its pool, the lowest first, and its size: an amount in powers of 1024,
such as `256M` or `4G`, or a share of the space the partitions before it leave on the disk, such
as `50%`, so `100%`, the default, is all that is left and no partition follows it. Its
`encryption` is false by default, or true, so the partition contains encrypted data
that `system.storage.unlocking` opens before anything reads it. A partition states no role, as
the owner decided on 2026-12-14: the bootloader names the partitions it needs, its EFI system
partition and its BIOS boot partition, in the channel `boot_partitions`, and the adapter of the
pool writes the type of its table for exactly those and the type of data for every other, so no
machine states a code of a table, and a pool `entire_disk`, whose single partition is the disk
itself, admits none that a bootloader names.
Every partition is one the machine declares: an EFI system partition and a BIOS boot partition are
partitions like any other, with their position, size and, for the EFI system partition, its
file system and mount point, and the bootloader names the one it fills, so no pool and no firmware
adds a partition, as the owner decided on 2026-12-11.

A partition of another system on a disk of the pool, such as Windows beside CymenixOS, states its
`preservation`: the `identifier` it has on the disk, its `PARTUUID`, such as the EFI system
partition the two systems share, which the bootloader names like any other. The pool finds it by that identifier,
retains its location, its size and its content, and puts the partitions of the system into the free
space around it.

The identifier of every other partition follows from the serial of its disk and the names of its
pool and of the partition, so it never changes. A partition has nothing to implement: its pool
writes it. Below it is either a file system or a subpool.
