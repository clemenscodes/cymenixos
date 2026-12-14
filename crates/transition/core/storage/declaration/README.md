# transition_core_storage_declaration

The storage a machine generation declares, as the command line reads it from the generation: the
`Declaration`, its disks by their roles and serials, its pools, its unlocking, the layers below its
root, the code of its bootloader and the name of the pool of its root.

A `Pool` names its disks by their roles and states the partition table of every role, a `Table` of
`transition_core_storage_table`, and the layer of every partition, a `PartitionLayer`: its name, its
number in the table and its `Container`. A `Container` is what a device contains: its `Opening`
where the unlocking opens it under a name of the device mapper, the tool of its shrinkage, and
either its `Subpool` with its `Volume`s, or its `FileSystem`, with the mount points of its
subvolumes and its `Replication`, `First` where the first disk of the pool has it, and `Every`
where every disk has a copy, as every copy of the EFI system partition. A `Volume` of a subpool
names its raw device and its tools and contains a `Container` of its own, so a volume opens at most
once on its raw device and contains a file system or a further subpool, nested to any depth.

Every layer states its `Tools`, the programs its adapter of the module system wrote: the probe, the
creation, the growth, the migration, the shrinkage, the mount, the opening and the closing, each
where the format has one. The domain never runs a tool and never reads its path: a `Tool` is the
name of a program that an adapter of the command line runs, so the decisions stay free of every
format.

The `Unlocking` states the `KeySource`, the path of the key file of its factor in the root, and its
`Overhead`, the bytes its header takes at the end of a partition it encrypts in place. Its
`Enrollment` names the `Card`s of the unlocking and its `PassphraseSecret`, none or the `source`,
the `name` and the `decryption` of the secret of the passphrase, a `Tool` that prints the
passphrase when a deployment runs it with the source and the name. The
`BootCode` names its `DiskCode`, the program that writes the code of the bootloader for the BIOS
with the pool and the BIOS boot partition it fills, none where the code lives in the gap of a
table of MBR, its `SystemCode`, the tree of the EFI system partition with the pool and the partition
it fills, the tree of the boot files and the mount point of the boot files. The installation fills
exactly the partitions they name, on every disk of their pool, and knows no partition by a kind.
