# The core image of GRUB

The core image of GRUB, which `platform.grub_installation` builds for `grub_bios` and `grub_efi`
with `grub-mkimage` from the package `grub` in the `format` its caller names: `i386-pc` for the
BIOS boot partition or the gap before the first partition of a disk, `i386-pc-eltorito` for the
image the BIOS loads from an optical disc through El Torito, or `x86_64-efi` for the program UEFI
starts from the EFI system partition. Its caller adds the `platform_modules` of its firmware, such
as `biosdisk` for the BIOS, to the modules every menu of the bootloader needs: the reading of GPT,
MBR, the volumes of LVM, such as a `/boot` that grows, ext4, btrfs, FAT, squashfs and ISO 9660, the search, the menu, the start of Linux and the
graphics of an appearance. Its embedded configuration searches every disk for the menu at
`menu_search_path` and reads it, so the image needs no module and no file of its own on the disk.
