# GRUB for the BIOS

The adapter `grub_bios` of the port `system.startup.bootloader`: GRUB for a firmware that starts the
boot sector of the disk, as BIOS and Libreboot with SeaBIOS do. It depends on the platform of the
firmware and refuses a firmware that starts anything else, such as Libreboot with GRUB. Its menu, its settings and its steps are
those of the menu of GRUB of the platform, `platform.grub_menu`, which both adapters share. Its
interface states its `installation`: `disk` is the program of its part `installation`, which writes
`boot.img` into the first sector of a disk and the core image of its part `core_image` into the
partition of the purpose `boot_code`, where the BIOS finds GRUB, which then reads the menu from the
disk, and `optical_disc` is the core image of its part `core_image` in the format of El Torito,
which the BIOS loads from an optical disc and which then reads the menu from the disc.
