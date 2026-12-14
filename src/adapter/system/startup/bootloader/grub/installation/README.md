# The installation of GRUB

What every GRUB that a firmware starts from a disk shares, `grub_bios` and `grub_efi`, as
the part `installation` of the family `grub`, a function of the core and the packages of the adapter that calls it,
and of the path at which GRUB finds its menu. It yields the code of GRUB for every kind of start,
which each GRUB places where its settings name it, so a GRUB that names both a BIOS boot partition
and an EFI system partition starts its disk through the BIOS and through UEFI: `disk`, the program of its part
`boot_sector`, which writes `boot.img` and the core image of the part `core_image` of the family for the BIOS
into the BIOS boot partition or the gap of a disk of MBR; `optical_disc`, the core image in the
format of El Torito; and `efi_system`, the tree of its part `system_tree`, the core image for
`x86_64-efi` at `EFI/BOOT/BOOTX64.EFI`, with the module `efifwsetup` of the command `fwsetup` and the module `bootnext` of the command
`bootnext`, which the platform adds to GRUB, so an entry of the menu starts an entry of the firmware
once. Each core image embeds the search for the menu and reads it.
