# The core image of GRUB

The core image of GRUB, which `platform.grub_installation` builds for `grub_bios` and `grub_efi`
with `grub-mkimage` from the package `grub` in the `format` its caller names: `i386-pc` for the
BIOS boot partition or the gap before the first partition of a disk, `i386-pc-eltorito` for the
image the BIOS loads from an optical disc through El Torito, or `x86_64-efi` for the program UEFI
starts from the EFI system partition. Its caller adds the `platform_modules` of its firmware, such
as `biosdisk` for the BIOS, to the modules every menu of the bootloader needs: the reading of GPT,
MBR, the volumes of LVM, such as a `/boot` that grows, ext4, btrfs, ZFS, FAT, squashfs and ISO 9660, the search, the menu, the start of Linux and the
graphics of an appearance. Its embedded configuration searches every disk for the menu at
`menu_search_path` and reads it, so the image needs no module and no file of its own on the disk.

Under Secure Boot, GRUB hands every kernel to the verifier `shim_lock`, which asks shim and refuses
the kernel with `shim protocols not found` where no shim started GRUB. Where its caller states
`firmware_verification`, as `grub_installation` does for a declared signature of the start, the
image of `x86_64-efi` is built with `--disable-shim-lock`, so GRUB starts every kernel through
`LoadImage` of the firmware, which checks its signature against `db`, as it does for an image
whose menu GRUB checks with `public_keys`.
