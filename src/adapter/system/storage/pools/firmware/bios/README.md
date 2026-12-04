# BIOS

The adapter `bios` of the port `system.storage.pools.(pool).firmware`: a pool whose disks the
legacy BIOS starts. It adds the BIOS boot partition `bios_boot` of 1 MiB to every disk of its pool,
which has no file system. The BIOS starts the first sector of the disk, and on a GUID partition
table a bootloader such as GRUB or limine writes the rest of its code into this partition, the type
`21686148-6449-6E6F-744E-656564454649` that GRUB names for it, so the first sector finds it. 1 MiB
is what GRUB recommends, above the 31 KiB it needs at least. A pool of the table MBR keeps that code
in the gap before its first partition instead and leaves the partition out.
