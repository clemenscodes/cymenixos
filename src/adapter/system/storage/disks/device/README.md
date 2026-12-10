# Device

The adapter `device` of the port `system.storage.disks`: the real disks of a machine. It writes no
image and names no disk to attach. Its interface states `storage`, the document `storage.json`
that the platform places into every generation, which the command line `cymenixos` reads to install
the storage with `cymenixos install` and to migrate it with `cymenixos migrate`, as the section
"Install and migrate" of `docs/ARCHITECTURE.md` states.

The adapter knows no tool of a format. Every layer of the storage states the programs of its
`installation` in its interface beside its writer, and the document names them in the order of the
tree, as the writer of an image composes the writers: every disk by its role and serial; every pool
with the table of every role, the description its pool states; the layer of every partition by its
name and number, with the layer of a container: its `openings` where the unlocking opens it, one
for the copy on every disk of the pool, its `subpool` with its tools and its volumes, or its
`file_system`, `first` where only the first disk of the pool has it and `every` for the EFI system
partition that the firmware of the pool adds to every disk, and the `shrinkage` of its file
system, which an encryption in place needs. Every volume of a subpool states its name, its device,
the tools its subpool states for it and the same layer of a container: its `openings`, the one
opening of an encrypted volume by the key of its place in the unlocking, the `subpool` below it,
whose volumes nest the same way to any depth, its `file_system` and its `shrinkage`. The document
nests the subpools by reading them from one table of every subpool by its place, so no function
recurses; the unlocking
with its tools, the source of its key and the overhead of its header; the swap and the persistence
as the layers below the root; and the code of the bootloader with the mount point of its boot files.

An evaluation refuses a pool whose adapter states no table, a file system, a subpool or an unlocking
whose adapter states no installation, a pool of several disks whose partition of the owner
contains a file system, since only a subpool spans the partition of that name on every
disk, and the errors of `boot_errors` of `src/core/storage`: a bootloader that cannot fill a boot
partition of the pool of the root, a pool without one it can fill, and boot files on a format it
cannot read. The README of the port `system.storage.disks` states how the concepts that follow
this adapter plug into it.

A machine whose unlocking reads the key of a disk from a file, and whose bootloader packs that
file into the archive of the early files, needs its boot files on an encrypted partition: on a
plaintext file system, whoever reads the disk reads the key. Any other early file, such as the
host key of the endpoint of the unlock, may be on a plaintext boot file system.
