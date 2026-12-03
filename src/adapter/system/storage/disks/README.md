# Disks

The port `system.storage.disks`: the disks a machine writes from its storage, the pools with
their partitions and file systems, the root, the boot files and the menu of its bootloader, and
the generation of every flavor. It reads the root of the storage, the disks of the machine by
their roles, the interface of every pool, of the file system of every partition and of every
subpool and volume, of the unlocking where the machine encrypts,
of the bootloader, of the hierarchy of every flavor, and the collection of the flavors
with its default flavor, and knows no format itself.

Its interface states its `writer`, the program that writes the disks into the current directory
from a generation of the machine, and its `disks`, every disk the writer writes, each with its
role, the serial of that disk, the file it writes and its `medium`, `fixed_disk` or
`optical_disc`, so whatever starts the machine attaches every disk by its serial as the drive its
medium needs.
Where the bootloader states an archive of early files, its interface also states the
`early_archive`, the file of that archive the writer leaves in the current directory, so whatever
starts the kernel of the machine without its bootloader hands it the early files of the first
start beside the initramfs.
