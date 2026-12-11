# GRUB for the BIOS

The adapter `grub_bios` of the port `system.startup.bootloader`: GRUB for a firmware that starts the
boot sector of the disk, as BIOS and Libreboot with SeaBIOS do. It depends on the platform of the
firmware and refuses a firmware that starts anything else, such as Libreboot with GRUB. Its menu, its settings and its steps are
those of the menu of GRUB of the platform, `platform.grub_menu`, which both adapters share. Its
interface states the `installation` of `platform.grub_installation`, which `grub_efi` shares:
`disk` writes `boot.img` into the first sector of every disk of the pool its setting `bios_boot`
names and the core image for the BIOS into the BIOS boot partition that setting names, or, where it
names no partition, into the gap before the first partition of a disk of MBR, where the BIOS finds
GRUB, which then reads the menu from the disk, and `optical_disc` is that core image in the format
of El Torito, which the BIOS loads from an optical disc. Its setting `bios_boot`, the `pool` and
the `partition`, has no default: a machine always states where the code goes, a pool `gpt` names
its BIOS boot partition of the type `21686148-6449-6e6f-744e-656564454649`, and a medium whose
writer places no code, such as an optical disc or the system in memory, names its pool without a
partition. A partition the pool does not declare, or one of another type, is an error of the
storage.
