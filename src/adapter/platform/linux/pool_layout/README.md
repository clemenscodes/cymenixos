# The layout of a pool

What the pools of a partition table share, `gpt` and `mbr`, as `platform.pool_layout`, a function
of the core, the ports and the packages of the adapter that calls it. Its `outcome` receives the
`table`, the `identifiers` of the table for a disk and for a partition, the `partition_reference`
and the `extra_errors` of the adapter, and yields the outcome of the pool from its node, its entries
and its dependencies.

The partitions of the firmware of the pool come first, at the position 0, in the order of the
firmware, then the partitions of the owner in the order of their positions. A table `mbr` leaves
the BIOS boot partition out, since the code of the BIOS lives in its gap, and a foreign partition of
the kind `efi_system` replaces the EFI system partition of the firmware, so the two systems share
one. Every partition receives its `number`, from 1 on, and on a table `mbr` with more than four
partitions the logical ones from 5 on, and the identifier of its copy on every disk, the one its
owner states for a foreign partition. The file system a partition of the firmware has is the
declaration of `platform.file_system_declarations` of its format, on the device of the partition,
with the options `umask=0077`, so only root reads the EFI system partition, and its contributions,
the modules, the mount at `/efi` and the reading by the firmware for the bootloader, are those of
the pool, which states every partition as a device the firmware sees with no driver. Every partition whose `encryption` is
`ciphertext` reaches `system.storage.unlocking` as an encrypted place, the names of the pool and
of the partition, with its copy on every disk by its role and its device, the link below
`/dev/disk/by-partuuid` or `/dev/disk/by-partlabel` that its `partition_reference` names.

The `tables` of the interface state the table of every role as a description of JSON: the scheme,
the reference, the identifier of the table and every partition with its name, identifier, kind,
size and preservation, `creation` or `foreign`. The adapter `device` writes them into the document
of the storage, and the writer of an image hands the one of its disk to `cymenixos table`. The
command line places, compares and writes the table itself: a disk without a signature gains the
table, a table that lacks partitions of the system gains them in its free space without a change
of the partitions it has, so a foreign partition and a partition of the system that exists stay
as they are, a partition that grows into the free space after it is a migration, and anything else
is a contradiction, which only an overwrite the person consents to replaces.

Its errors are those of the sizes of `src/core/storage`, a partition of the owner named as one of
the firmware, a foreign partition on a table `mbr`, whose signature renames every partition, a
foreign partition on a pool of several disks, the extra errors of the adapter and the errors of the
file systems of the firmware.
