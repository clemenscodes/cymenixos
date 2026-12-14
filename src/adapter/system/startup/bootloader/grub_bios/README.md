# GRUB for the BIOS

The adapter `grub_bios` of the port `system.startup.bootloader`: GRUB for a firmware that starts the
boot sector of the disk, as BIOS and Libreboot with SeaBIOS do. It depends on the platform of the
firmware and refuses a firmware that starts anything else, such as Libreboot with GRUB. Its menu, its settings and its phases are
those of the menu of the family `grub`, which both adapters share. Its
offer in the channel `bootloader` states the `installation` of the family `grub`, which `grub_efi` shares:
`disk` writes `boot.img` into the first sector of every disk of the pool its setting `bios_boot`
names and the core image for the BIOS into the BIOS boot partition that setting names, or, where it
names no partition, into the gap before the first partition of a disk of MBR, where the BIOS finds
GRUB, which then reads the menu from the disk, and `optical_disc` is that core image in the format
of El Torito, which the BIOS loads from an optical disc. Its setting `bios_boot`, the `pool` and
the `partition`, has no default: a machine always states where the code goes, a pool `gpt` names
its partition of the role `bios_boot`, and a medium whose
writer places no code, such as an optical disc or the system in memory, names its pool without a
partition. A partition the pool does not declare, or one of another role, is an error of the
storage.

It depends on the port `system.startup.signature`, where the machine states one, whose program
`file` writes the signatures of the boot files its setting `signature` names; such a setting without
that port is an error.

It reads the values the selected adapters offer in the channel `boot` of the interface `linux`.

It offers the partition it names, its `bios_boot`, in the channel `boot_partitions`, whatever its
errors, so the adapter of the pool types exactly those partitions and the pull never waits for its
menu.

In a machine that QEMU emulates it offers in the channel `emulation` to sign nothing, since its
signature asks a card of the owner.
