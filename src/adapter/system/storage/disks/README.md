# Disks

The port `system.storage.disks`: the disks a machine writes from its storage, the pools with
their partitions and file systems, the root, the boot files and the menu of its bootloader, and
the generation of every flavor. It reads the root of the storage, the disks of the machine by
their roles, the interface of every pool, of the file system of every partition and of every
volume, of the bootloader, of the hierarchy of every flavor, and the collection of the flavors
with its default flavor, and knows no format itself.

Its interface states its `writer`, the program that writes the disks into the current directory
from a generation of the machine, and its `disks`, every disk the writer writes, each with its
role, the serial of that disk and the file it writes, so whatever starts the machine attaches
every disk by its serial.
