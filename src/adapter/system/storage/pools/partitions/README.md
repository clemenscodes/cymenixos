# Partitions

The port `system.storage.pools.(pool).partitions.(partition)`: a partition of a pool, with its
position on the disks of its pool, the lowest first, and its size: an amount in powers of 1024,
such as `256M` or `4G`, or a share of the space the partitions before it leave on the disk, such
as `50%`, so `100%`, the default, is all that is left and no partition follows it. Its
`encryption` is `plaintext` by default, or `ciphertext`, so the partition contains encrypted data
that `system.storage.unlocking` opens before anything reads it. The partitions the firmware of the
pool needs, the BIOS boot partition and the EFI system partition, are never stated here: the
firmware of the pool adds them before every partition of the owner.

A partition of another system on a disk of the pool, such as Windows beside CymenixOS, states its
`preservation`: the `identifier` it has on the disk, its `PARTUUID`, and its `kind`, `data` by
default or `efi_system` for an EFI system partition the two systems share, which then replaces the
one the firmware `uefi` would add. The pool finds it by that identifier, keeps its place, its size
and its content, and puts the partitions of the system into the free space around it.

The identifier of every other partition follows from the serial of its disk and the names of its
pool and of the partition, so it never changes. A partition has nothing to implement: its pool
writes it. Below it is either a file system or a subpool.
