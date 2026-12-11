# Partitions

The port `system.storage.pools.(pool).partitions.(partition)`: a partition of a pool, with its
position on the disks of its pool, the lowest first, and its size: an amount in powers of 1024,
such as `256M` or `4G`, or a share of the space the partitions before it leave on the disk, such
as `50%`, so `100%`, the default, is all that is left and no partition follows it. Its
`encryption` is `plaintext` by default, or `ciphertext`, so the partition contains encrypted data
that `system.storage.unlocking` opens before anything reads it. Its `type` is the type the
partition table records for it, the type GUID on a pool `gpt` and the type byte on a pool `mbr`,
which every partition of such a pool states, as the README of `platform.pool_layout` names them.
Every partition is one the machine declares: an EFI system partition and a BIOS boot partition are
partitions like any other, with their position, size, type and, for the EFI system partition, its
file system and mount point, and the bootloader names the one it fills, so no pool and no firmware
adds a partition, as the owner decided on 2026-12-11.

A partition of another system on a disk of the pool, such as Windows beside CymenixOS, states its
`preservation`: the `identifier` it has on the disk, its `PARTUUID`, beside its `type`, such as
the type of an EFI system partition the two systems share. The pool finds it by that identifier,
keeps its place, its size and its content, and puts the partitions of the system into the free
space around it.

The identifier of every other partition follows from the serial of its disk and the names of its
pool and of the partition, so it never changes. A partition has nothing to implement: its pool
writes it. Below it is either a file system or a subpool.
