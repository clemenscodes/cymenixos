# The layout of a pool

What the pools of a partition table share, `gpt` and `mbr`, as `platform.pool_layout`, a function
of the core, the ports and the packages of the adapter that calls it. Its `outcome` receives the
`table`, the `identifiers` of the table for a disk and for a partition, the `partition_reference`
and the `extra_errors` of the adapter, and yields the outcome of the pool from its node, its entries
and its dependencies.

The partitions are those the machine declares, in the order of their positions, and nothing else:
a pool adds no partition of a firmware, so an EFI system partition or a BIOS boot partition is an
ordinary partition the machine states with its position, its size, its file system and its type.
Every partition states its `type`, the type of the partition table for it: on a table `gpt` its
type GUID, such as `c12a7328-f81f-11d2-ba4b-00a0c93ec93b` for an EFI system partition or
`0fc63daf-8483-4772-8e79-3d69d8477de4` for the data of Linux, and on a table `mbr` its type byte in
hexadecimal, such as `ef` or `83`; a partition without one, or with one of another shape, is an
error at `partitions.<partition>.type`. Every partition receives its `number`, from 1 on, and on a
table `mbr` with more than four partitions the logical ones from 5 on, and the identifier of its
copy on every disk, the one its owner states for a foreign partition. Every partition whose
`encryption` is `ciphertext` reaches `system.storage.unlocking` as an encrypted place, the names of
the pool and of the partition, with its copy on every disk by its role and its device, the link
below `/dev/disk/by-partuuid` or `/dev/disk/by-partlabel` that its `partition_reference` names.

The `tables` of the interface state the table of every role as a description of JSON: the scheme,
the reference, the identifier of the table and every partition with its name, identifier, type,
size and preservation, `creation` or `foreign`. The adapter `device` writes them into the document
of the storage, and the writer of an image hands the one of its disk to `cymenixos table`. The
command line places, compares and writes the table itself: a disk without a signature gains the
table, a table that lacks partitions of the system gains them in its free space without a change
of the partitions it has, so a foreign partition and a partition of the system that exists stay
as they are, a partition that grows into the free space after it is a migration, and anything else
is a contradiction, which only an overwrite the person consents to replaces.

Its errors are those of the sizes of `src/core/storage`, a partition without a type of the shape
of its table, a foreign partition on a table `mbr`, whose signature renames every partition, a
foreign partition on a pool of several disks and the extra errors of the adapter.
