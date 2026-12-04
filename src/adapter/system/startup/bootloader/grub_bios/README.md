# GRUB for the BIOS

The adapter `grub_bios` of the port `system.startup.bootloader`: GRUB for a firmware that starts the
boot sector of the disk, as BIOS and Libreboot with SeaBIOS do. It depends on the platform of the
firmware and refuses a firmware that starts anything else, such as Libreboot with GRUB. Its menu, its settings and its steps are
those of the menu of GRUB of the platform, `platform.grub_menu`, which both adapters share. Its
interface states the `installation` of `platform.grub_installation`, which `grub_efi` shares:
`disk` writes `boot.img` into the first sector of a disk and the core image for the BIOS into the
BIOS boot partition that the firmware `bios` of its pool adds, or into the gap before the first
partition of a disk of MBR, where the BIOS finds GRUB, which then reads the menu from the disk,
`optical_disc` is that core image in the format of El Torito, which the BIOS loads from an optical
disc, and `efi_system` is the tree of GRUB for UEFI, which fills the EFI system partition of a disk
of the pool firmware `hybrid`, so such a disk also starts through UEFI.
