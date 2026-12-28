# The layout of a pool

The family `layout` beside the adapters of `system.storage.pools.(pool)`: what the pools of a
partition table share, `gpt` and `mbr`, which read it from
`cymenixos.tree.families."system/storage/pools/layout"`. Its `outcome` receives the
`table`, the `types` of the table, `data`, `efi_system` and `bios_boot`, its `boot_code_gap`,
whether the table retains the code of a bootloader for the BIOS in the gap before its first
partition, the `identifiers` of the table for a
disk and for a partition, the `partition_reference`
and the `extra_errors` of the adapter, and yields the outcome of the pool from its node, its entries
and its dependencies.

The partitions are those the machine declares, in the order of their positions, and nothing else:
a pool adds no partition of a firmware, so an EFI system partition or a BIOS boot partition is an
ordinary partition the machine states with its position, its size and its file system. The
bootloader names the partitions it needs in the channel `boot_partitions`, which the adapter reads,
and the partition it names as its `efi_system` takes the type `efi_system`, the one it names as its
`bios_boot` the type `bios_boot`, and every other partition the type `data`. Reading a channel
orders no instances, so the pull is no cycle. The adapter states the type of its table for every
kind it records: on a table `gpt` the type GUID,
such as `c12a7328-f81f-11d2-ba4b-00a0c93ec93b` for `efi_system`,
`21686148-6449-6e6f-744e-656564454649` for `bios_boot` and `0fc63daf-8483-4772-8e79-3d69d8477de4`
for `data`, and on a table `mbr` the type byte in hexadecimal, `ef` for `efi_system` and `83` for
`data`; a partition the bootloader names for a type its table does not record is an error at
`partitions.<partition>`, and a location of the BIOS boot without a partition on a table without a
gap is an error at `partitions`. Every partition receives its `index`, from 1 on, and on a
table `mbr` with more than four partitions the logical ones from 5 on, and the identifier of its
copy on every disk, the one its owner states for a foreign partition. Every partition whose
`encryption` is true is a value of the channel `unlocking` of the interface `linux`, which
the interface of the pool offers and its `realizations` name, as an encrypted location, the names of
the pool and of the partition, with its copy on every disk by its role and its device, the link
below `/dev/disk/by-partuuid` or `/dev/disk/by-partlabel` that its `partition_reference` names.

The `tables` of the interface state the table of every role as a description of JSON: the scheme,
the reference, the identifier of the table and every partition with its name, identifier, type,
size and preservation, `creation` or `foreign`. The adapter `device` writes them into the document
of the storage, and the writer of an image hands the one of its disk to `cymenixos table`. The
command line arranges, compares and writes the table itself: a disk without a signature gains the
table, a table that lacks partitions of the system gains them in its free space without a change
of the partitions it has, so a foreign partition and a partition of the system that exists stay
as they are, a partition that grows into the free space after it is a migration, and anything else
is a contradiction, which only an overwrite the account consents to replaces.

Its errors are those of the sizes of `src/core/storage`, a partition the bootloader names for a
type its table does not record, a location of the BIOS boot without a partition on a table without a
gap, a foreign partition on a table `mbr`, whose signature renames every partition, a
foreign partition on a pool of several disks and the extra errors of the adapter.
